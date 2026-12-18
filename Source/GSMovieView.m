/** <title>GSMovieView</title>

    <abstract>Encapsulate a movie with audio clock-driven synchronization</abstract>

    This implementation uses the audio clock as the master timing reference.
    Video frames are synchronized to the audio clock to ensure proper
    audio-video synchronization. When no audio is present, the system
    falls back to system time-based synchronization.

    Copyright <copy>(C) 2025 Free Software Foundation, Inc.</copy>

    Author: Gregory Casamento <greg.casamento@gmail.com>
    Date: June 2024

    This file is part of the GNUstep GUI Library.

    This library is free software; you can redistribute it and/or
    modify it under the terms of the GNU Lesser General Public
    License as published by the Free Software Foundation; either
    version 2 of the License, or (at your option) any later version.

    This library is distributed in the hope that it will be useful,
    but WITHOUT ANY WARRANTY; without even the implied warranty of
    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.	 See the GNU
    Lesser General Public License for more details.

    You should have received a copy of the GNU Lesser General Public
    License along with this library; see the file COPYING.LIB.
    If not, see <http://www.gnu.org/licenses/> or write to the
    Free Software Foundation, 51 Franklin Street, Fifth Floor,
    Boston, MA 02110-1301, USA.
*/

#import "config.h"

#import <Foundation/NSArray.h>
#import <Foundation/NSData.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSLock.h>
#import <Foundation/NSTimer.h>
#import <Foundation/NSThread.h>
#import <Foundation/NSURL.h>

#import "AppKit/NSApplication.h"
#import "AppKit/NSBezierPath.h"
#import "AppKit/NSColor.h"
#import "AppKit/NSFont.h"
#import "AppKit/NSParagraphStyle.h"
#import "AppKit/NSStringDrawing.h"
#import "AppKit/NSAttributedString.h"
#import "AppKit/NSGraphics.h"
#import "AppKit/NSImage.h"
#import "AppKit/NSImageRep.h"
#import "AppKit/NSLayoutManager.h"
#import "AppKit/NSMovie.h"
#import "AppKit/NSPasteboard.h"
#import "AppKit/NSProgressIndicator.h"
#import "AppKit/NSTextContainer.h"
#import "AppKit/NSTextStorage.h"

#import "GSMovieView.h"
#import "GSAudioPlayer.h"
#import "GSAVUtils.h"

#define BUFFER_SIZE 2048

// Ignore the warning this will produce as it is intentional.
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wobjc-protocol-method-implementation"

// Category smash this method to get the proper types.
@interface NSMovie (AVCodec)
@end

@implementation NSMovie (AVCodec)

+ (NSArray*) movieUnfilteredFileTypes
{
  NSMutableSet *extensionsSet = [NSMutableSet set];
  void *opaque = NULL;
  const AVOutputFormat *ofmt = NULL;

  // Iterate over all muxers
  while ((ofmt = av_muxer_iterate(&opaque)))
    {
      if (ofmt->extensions)
	{
	  NSString *extString = [NSString stringWithUTF8String: ofmt->extensions];
	  NSArray *exts = [extString componentsSeparatedByString: @","];
	  [extensionsSet addObjectsFromArray: exts];
	}
    }

  // Convert to sorted array
  return [[extensionsSet allObjects] sortedArrayUsingSelector:@selector(compare:)];
}

+ (NSArray*) movieUnfilteredPasteboardTypes
{
  NSMutableSet *result = [NSMutableSet set];
  const AVCodec *codec = NULL;
  void *i = 0;

  while ((codec = av_codec_iterate(&i)))
    {
      if (av_codec_is_decoder(codec) && codec->type == AVMEDIA_TYPE_VIDEO)
	{
	  [result addObject: [NSString stringWithUTF8String: codec->name]];
	}
    }

  // Convert to sorted array
  return [[result allObjects] sortedArrayUsingSelector:@selector(compare:)];
}

@end

@interface NSMovieView (AVCodec)
@end

@implementation NSMovieView (AVCodec)

// Make sure we have all of the video and audio components, to build this...
+ (id) allocWithZone: (NSZone *)zone
{
  if (self == [NSMovieView class])
    {
      return [GSMovieView allocWithZone: zone];
    }
  return [super allocWithZone: zone];
}

@end

#pragma clang diagnostic pop

@interface GSMovieView (Private)
- (BOOL) _seekPlaybackToTimeAfterStop: (int64_t)timestamp;
@end

// NSMovieView subclass that does all of the actual work of decoding...
@implementation GSMovieView

- (instancetype) initWithFrame: (NSRect)frame
{
  self = [super initWithFrame: frame];
  if (self != nil)
    {
      // Objects...
      _currentFrame = nil;
      _videoThread = nil;
      _feedThread = nil;
      _audioPlayer = [[GSAudioPlayer alloc] init];
      _videoPackets = [[NSMutableArray alloc] init];
      _videoPacketsLock = [NSLock new];
      _stateLock = [NSRecursiveLock new];

      // AV...
      _videoCodecCtx = NULL;
      _formatCtx = NULL;
      _swsCtx = NULL;
      _stream = NULL;
      _lastPts = 0;
      _videoClockStartTime = 0;
      _videoClockStartPTS = 0;
      _frameCount = 0;
      _frameGeneration = 0;
      _fps = 0.0;
      _resumeTime = AV_NOPTS_VALUE;

      // Flags...
      _flags.playing = NO;
      _started = NO;
      _reachedEOF = NO;
    }
  return self;
}

- (void)dealloc
{
  [_subtitleTimer invalidate];
  DESTROY(_subtitleTimer);
  // Stop all playback and clean up
  [self stop: nil];
  [self _stopFeed];

  // Cancel and clean up threads if they still exist
  if (_feedThread)
    {
      [_feedThread cancel];
      DESTROY(_feedThread);
    }

  if (_videoThread)
    {
      [_videoThread cancel];
      DESTROY(_videoThread);
    }

  // Clean up AV structures
  if (_videoFrame)
    {
      av_frame_free(&_videoFrame);
    }

  if (_videoCodecCtx)
    {
      avcodec_free_context(&_videoCodecCtx);
    }

  if (_swsCtx)
    {
      sws_freeContext(_swsCtx);
    }

  // Close format context
  if (_formatCtx)
    {
      avformat_close_input(&_formatCtx);
    }

  // Destroy objects
  DESTROY(_videoPackets);
  DESTROY(_videoPacketsLock);
  DESTROY(_stateLock);
  DESTROY(_audioPlayer);
  DESTROY(_currentFrame);

  [super dealloc];
}

// Private methods...
- (void) _startFeed
{
  [_stateLock lock];
  if (_feedThread != nil)
    {
      NSDebugLog(@"[GSMovieView] Feed thread already exists");
      [_stateLock unlock];
      return;
    }

  [self setRate: 1.0 / 30.0];

  _feedThread = [[NSThread alloc] initWithTarget:self selector:@selector(feed) object:nil];
  [_feedThread start];

  NSDebugLog(@"[GSMovieView] Feed thread started | Timestamp: %ld", av_gettime());
  [_stateLock unlock];
}

- (void) _stopFeed
{
  [_stateLock lock];
  if (_feedThread != nil)
    {
      [_feedThread cancel];

      // Do not reuse or free the decoder until its worker has exited.
      while (![_feedThread isFinished])
	{
	  usleep(1000);
	}

      // Don't destroy the thread reference immediately - let start method handle it
      // This allows us to check if the thread finished and needs restarting
      NSDebugLog(@"[GSMovieView] Feed thread stopped | Timestamp: %ld", av_gettime());
    }
  [_stateLock unlock];
}

// Overridden methods from the superclass...
- (BOOL) isPlaying
{
  BOOL playing;

  [_stateLock lock];
  // More robust check: ensure we have both the flag and active threads
  playing = _flags.playing && (_videoThread != nil || _feedThread != nil);
  [_stateLock unlock];

  return playing;
}

- (void) _clearVideoPackets
{
  // Clear existing video packets
  [_videoPacketsLock lock];
  [_videoPackets removeAllObjects];
  [_videoPacketsLock unlock];  
}

- (IBAction) start: (id)sender
{
  [_stateLock lock];
  if (_flags.playing)
    {
      NSDebugLog(@"[GSMovieView] Already running, ignoring start request | Timestamp: %ld", av_gettime());
      [_stateLock unlock];
      return;
    }

  if (!_formatCtx || !_stream)
    {
      NSDebugLog(@"[GSMovieView] Cannot start - no media loaded | Timestamp: %ld", av_gettime());
      [_stateLock unlock];
      return;
    }

  NSDebugLog(@"[GSMovieView] Starting video playback | Timestamp: %ld, lastPts = %ld",
	av_gettime(), _lastPts);

  _flags.playing = YES;
  _started = NO; // Reset for synchronization
  _videoClockStartTime = 0;
  _videoClockStartPTS = 0;
  _frameCount = 0;

  [_audioPlayer setNeedsRestart: NO];
  if (_reachedEOF)
    {
      NSDebugLog(@"[GSMovieView] Restarting from EOF, seeking to beginning | Timestamp: %ld", av_gettime());

      _resumeTime = AV_NOPTS_VALUE;
      [self _clearVideoPackets];
      [_audioPlayer flushSubtitles];

      // Seek back to the beginning
      if (av_seek_frame(_formatCtx, _videoStreamIndex, 0, AVSEEK_FLAG_BACKWARD) >= 0)
	{
	  NSDebugLog(@"[GSMovieView] rewind successful");
	  _reachedEOF = NO;
	  // Reset codec state
	  if (_videoCodecCtx)
	    {
	      avcodec_flush_buffers(_videoCodecCtx);
	    }
	}
      else
	{
	  NSDebugLog(@"[GSMovieView] Failed to seek back to beginning for restart | Timestamp: %ld", av_gettime());
	}
    }

  // Start feed thread if not already started or if it finished
  if (_feedThread == nil || [_feedThread isFinished])
    {
      [self setRate: 1.0];

      // Clean up old thread reference if it finished
      if (_feedThread && [_feedThread isFinished])
	{
	  DESTROY(_feedThread);
	}

      _feedThread = [[NSThread alloc] initWithTarget: self
					    selector: @selector(feed)
					      object: nil];
      [_feedThread start];
    }

  // Start video processing thread
  if (_videoThread == nil || [_videoThread isFinished])
    {
      // Clean up old thread reference if it finished
      if (_videoThread && [_videoThread isFinished])
	{
	  DESTROY(_videoThread);
	}

      _videoThread = [[NSThread alloc] initWithTarget: self
					     selector: @selector(videoThreadEntry)
					       object: nil];
      [_videoThread start];
    }

  [self performSelectorOnMainThread: @selector(_startSubtitleTimer)
                         withObject: nil waitUntilDone: NO];

  // Start audio playback
  if (_audioPlayer && _audioStreamIndex >= 0)
    {
      NSDebugLog(@"[GSMovieView] Video playback started successfully | Timestamp: %ld", av_gettime());
      [_audioPlayer start];
    }
  [_stateLock unlock];
}

- (IBAction) stop: (id)sender
{
  int64_t stopTime = 0;

  [NSObject cancelPreviousPerformRequestsWithTarget: self];
  [_stateLock lock];
  if (!_flags.playing && _videoThread == nil && _feedThread == nil)
    {
      NSDebugLog(@"[GSMovieView] Already stopped, ignoring stop request | Timestamp: %ld", av_gettime());
      [_stateLock unlock];
      return;
    }

  NSDebugLog(@"[GSMovieView] Stopping video playback | Timestamp: %ld, lastPts = %ld",
	av_gettime(), _lastPts);

  if (_audioPlayer && [_audioPlayer isAudioStarted])
    {
      stopTime = [_audioPlayer currentPlaybackTime];
    }
  else
    {
      stopTime = [self getCurrentTimestamp];
    }

  _flags.playing = NO;
  [_subtitleTimer invalidate];
  DESTROY(_subtitleTimer);
  [self setNeedsDisplay: YES];

  /* Cancel both workers before waiting for audio output to finish. */
  [_videoThread cancel];
  [_feedThread cancel];

  // Stop audio playback first
  if (_audioPlayer)
    {
      [_audioPlayer stop];
    }

  // Cancel and wait for video thread
  if (_videoThread)
    {
      [_videoThread cancel];

      // Do not reuse or free the decoder until its worker has exited.
      while (![_videoThread isFinished])
	{
	  usleep(1000);
	}

      DESTROY(_videoThread);
    }

  // Cancel and wait for feed thread so later seeks do not race
  // against av_read_frame() on the same format context.
  if (_feedThread)
    {
      [_feedThread cancel];

      while (![_feedThread isFinished])
	{
	  usleep(1000);
	}

      DESTROY(_feedThread);
    }

  _frameGeneration++;

  // Clear video packet queue
  [self _clearVideoPackets];
  [self _seekPlaybackToTimeAfterStop: stopTime];

  NSDebugLog(@"[GSMovieView] Video playback stopped successfully | Timestamp: %ld", av_gettime());
  [_stateLock unlock];
}

- (void) setMuted: (BOOL)muted
{
  [super setMuted: muted];
  [_audioPlayer setMuted: muted];
}

- (void) setVolume: (float)volume
{
  [super setVolume: volume];
  [_audioPlayer setVolume: volume];
}

- (void) setMovie: (NSMovie *)movie
{
  [_stateLock lock];

  // Stop current playback
  [self stop: nil];

  [_audioPlayer reset];

  // Clean up existing format context
  if (_formatCtx)
    {
      avformat_close_input(&_formatCtx);
      _formatCtx = NULL;
    }

  // Reset stream indices
  _videoStreamIndex = -1;
  _audioStreamIndex = -1;
  _stream = NULL;
  _resumeTime = AV_NOPTS_VALUE;
  _reachedEOF = NO;
  _frameGeneration++;

  // Clear codec context
  if (_videoCodecCtx)
    {
      avcodec_free_context(&_videoCodecCtx);
      _videoCodecCtx = NULL;
    }

  // Clear scaling context
  if (_swsCtx)
    {
      sws_freeContext(_swsCtx);
      _swsCtx = NULL;
    }

  // Clear video frame
  if (_videoFrame)
    {
      av_frame_free(&_videoFrame);
      _videoFrame = NULL;
    }

  // Set the new movie
  [super setMovie: movie];

  [self setNeedsDisplay: YES];

  // Setup the new movie if provided
  if (movie != nil)
    {
      [self setup];
    }

  NSDebugLog(@"[GSMovieView] Movie changed | Timestamp: %ld", av_gettime());
  [_stateLock unlock];
}

- (NSRect) movieRect
{
  NSRect result = NSZeroRect;

  if (_stream != NULL)
    {
      // Retrieve codec parameters
      AVCodecParameters* codecpar = _stream->codecpar;

      // These are your video dimensions:
      CGFloat width = (CGFloat)(codecpar->width);
      CGFloat height = (CGFloat)(codecpar->height);

      result = NSMakeRect(0.0, 0.0, width, height);
    }

  return result;
}

- (IBAction)gotoPosterFrame: (id)sender
{
  [self stop: sender];

  // Go to the first frame (poster frame)
  if ([self seekToFrame: 0])
    {
      [self displayCurrentFrame];
      NSDebugLog(@"[GSMovieView] gotoPosterFrame successful | Timestamp: %ld", av_gettime());
    }
  else
    {
      NSDebugLog(@"[GSMovieView] gotoPosterFrame failed | Timestamp: %ld", av_gettime());
    }
}

- (IBAction)gotoBeginning: (id)sender
{
  [self stop: sender];

  // Go to timestamp 0 (beginning of movie)
  if ([self seekToTime: 0])
    {
      [self displayCurrentFrame];
      NSDebugLog(@"[GSMovieView] gotoBeginning successful | Timestamp: %ld", av_gettime());
    }
  else
    {
      NSDebugLog(@"[GSMovieView] gotoBeginning failed | Timestamp: %ld", av_gettime());
    }
}

- (IBAction)gotoEnd: (id)sender
{
  [self stop: sender];

  // Go to the end of the movie
  int64_t duration = [self getDuration];
  if (duration > 0)
    {
      // Seek to a small margin before the absolute end to avoid EOF issues
      // Use a smaller margin for short videos, larger for long ones
      int64_t margin = (duration > 10000000) ? 1000000 : (duration / 100); // 1s for long videos, 1% for short ones
      int64_t targetTime = duration - margin;

      // Ensure we don't go negative
      if (targetTime < 0)
        {
          targetTime = duration - 100000; // 100ms before end as fallback
        }

      if ([self seekToTime: targetTime])
	{
	  [self displayCurrentFrame];
	  NSDebugLog(@"[GSMovieView] gotoEnd successful to time %ld (duration: %ld) | Timestamp: %ld",
	        targetTime, duration, av_gettime());
	}
      else
	{
	  NSDebugLog(@"[GSMovieView] gotoEnd failed to seek to time %ld | Timestamp: %ld",
	        targetTime, av_gettime());
	}
    }
  else
    {
      NSDebugLog(@"[GSMovieView] gotoEnd failed - no duration available | Timestamp: %ld", av_gettime());
    }
}

- (IBAction) stepForward: (id)sender
{
  BOOL wasPlaying = [self isPlaying];
  [self stop: sender];

  if (_fps > 0.0)
    {
      // Calculate frame duration in microseconds
      int64_t frameDuration = (int64_t)(1000000.0 / _fps);
      int64_t currentTime = [self getCurrentTimestamp];
      int64_t nextFrameTime = currentTime + frameDuration;

      // Don't seek beyond the duration
      int64_t duration = [self getDuration];
      if (duration > 0 && nextFrameTime >= duration)
	{
	  nextFrameTime = duration - 1000; // Just before the end
	}

      if ([self seekToTime: nextFrameTime])
	{
	  [self displayCurrentFrame];
	  NSDebugLog(@"[GSMovieView] stepForward successful to time %ld | Timestamp: %ld",
		nextFrameTime, av_gettime());

	  // If it was playing before, resume playback after a short delay
	  if (wasPlaying)
	    {
	      [self performSelector: @selector(start:)
			 withObject: sender
			 afterDelay: 0.1];
	    }
	}
      else
	{
	  NSDebugLog(@"[GSMovieView] stepForward failed | Timestamp: %ld", av_gettime());
	}
    }
  else
    {
      NSDebugLog(@"[GSMovieView] stepForward failed - no frame rate available (fps: %f) | Timestamp: %ld",
	    _fps, av_gettime());
    }
}

- (IBAction) stepBack: (id)sender
{
  BOOL wasPlaying = [self isPlaying];
  [self stop: sender];

  // Check if we have valid format context and stream
  if (!_formatCtx || !_stream)
    {
      NSDebugLog(@"[GSMovieView] stepBack failed - no media loaded | Timestamp: %ld", av_gettime());
      return;
    }

  if (_fps > 0.0)
    {
      // Calculate frame duration in microseconds
      int64_t frameDuration = (int64_t)(1000000.0 / _fps);
      int64_t currentTime = [self getCurrentTimestamp];
      int64_t prevFrameTime = currentTime - frameDuration;

      // Don't go before the beginning
      if (prevFrameTime < 0)
	{
	  prevFrameTime = 0;
	}

      NSDebugLog(@"[GSMovieView] stepBack: current=%ld, target=%ld, fps=%.2f | Timestamp: %ld",
	    currentTime, prevFrameTime, _fps, av_gettime());

      if ([self seekToTime: prevFrameTime])
	{
	  [self displayCurrentFrame];
	  NSDebugLog(@"[GSMovieView] stepBack successful to time %ld | Timestamp: %ld",
		prevFrameTime, av_gettime());

	  // If it was playing before, resume playback after a short delay
	  if (wasPlaying)
	    {
	      [self performSelector: @selector(start:)
			 withObject: sender
			 afterDelay: 0.1];
	    }
	}
      else
	{
	  NSDebugLog(@"[GSMovieView] stepBack failed to seek to time %ld | Timestamp: %ld",
	        prevFrameTime, av_gettime());
	}
    }
  else
    {
      // Fallback: try to step back by a fixed amount if no frame rate is available
      int64_t currentTime = [self getCurrentTimestamp];
      int64_t fallbackStep = 1000000 / 30; // Assume 30fps as fallback (~33ms)
      int64_t prevFrameTime = currentTime - fallbackStep;

      if (prevFrameTime < 0)
	{
	  prevFrameTime = 0;
	}

      NSDebugLog(@"[GSMovieView] stepBack using fallback (no fps), target=%ld | Timestamp: %ld",
	    prevFrameTime, av_gettime());

      if ([self seekToTime: prevFrameTime])
	{
	  [self displayCurrentFrame];
	  NSDebugLog(@"[GSMovieView] stepBack fallback successful to time %ld | Timestamp: %ld",
		prevFrameTime, av_gettime());

	  if (wasPlaying)
	    {
	      [self performSelector: @selector(start:)
			 withObject: sender
			 afterDelay: 0.1];
	    }
	}
      else
	{
	  NSDebugLog(@"[GSMovieView] stepBack fallback failed - fps: %f | Timestamp: %ld",
		_fps, av_gettime());
	}
    }
}

// Video playback methods...
- (void) updateImage: (NSImage *)image
{
  ASSIGN(_currentFrame, image);
  [self setNeedsDisplay:YES];
}

- (void) updateImageForGeneration: (NSDictionary *)frameInfo
{
  NSNumber *generationNumber = [frameInfo objectForKey: @"generation"];

  if ([generationNumber unsignedIntegerValue] == _frameGeneration)
    {
      [self updateImage: [frameInfo objectForKey: @"image"]];
    }
}

// AppKit controls must only be touched on the main thread. Ignore updates
// queued before a stop, seek, or movie change.
- (void) updatePlaybackFields: (NSDictionary *)fields
{
  if ([[fields objectForKey: @"generation"] unsignedIntegerValue]
      != _frameGeneration)
    return;
  [_statusField setStringValue: [fields objectForKey: @"status"]];
  if ([_positionField respondsToSelector: @selector(setDoubleValue:)])
    [_positionField setDoubleValue: [[fields objectForKey: @"position"] doubleValue]];
}

- (void) drawRect: (NSRect)dirtyRect
{
  [super drawRect: dirtyRect];
  if (_currentFrame)
    {
      [_currentFrame drawInRect: [self bounds]];
    }
  NSString *subtitle = [self currentSubtitleText];
  if ([subtitle length])
    {
      NSRect bounds = [self bounds];
      CGFloat inset = 12;
      NSMutableParagraphStyle *style = [[NSParagraphStyle defaultParagraphStyle] mutableCopy];
      [style setAlignment: NSCenterTextAlignment];
      NSDictionary *attributes = [NSDictionary dictionaryWithObjectsAndKeys:
        [NSFont boldSystemFontOfSize: 20], NSFontAttributeName,
        [NSColor whiteColor], NSForegroundColorAttributeName,
        style, NSParagraphStyleAttributeName, nil];
      NSRect measured = [subtitle boundingRectWithSize:
        NSMakeSize(MAX(1, NSWidth(bounds) - 4 * inset), NSHeight(bounds))
        options: NSStringDrawingUsesLineFragmentOrigin attributes: attributes];
      CGFloat height = MIN(NSHeight(bounds), ceil(NSHeight(measured)) + inset);
      NSRect caption = NSMakeRect(NSMinX(bounds) + inset,
        [self isFlipped] ? NSMaxY(bounds) - height - inset : NSMinY(bounds) + inset,
        MAX(1, NSWidth(bounds) - 2 * inset), height);
      NSRect textRect = NSInsetRect(caption, inset, inset / 2);
      NSTextStorage *storage = [[NSTextStorage alloc]
        initWithString: subtitle attributes: attributes];
      NSLayoutManager *layout = [[NSLayoutManager alloc] init];
      NSTextContainer *container = [[NSTextContainer alloc]
        initWithContainerSize: textRect.size];
      NSBezierPath *background = [NSBezierPath bezierPath];
      NSRange glyphs;
      NSUInteger index;

      [container setLineFragmentPadding: 0];
      [layout addTextContainer: container];
      [storage addLayoutManager: layout];
      glyphs = [layout glyphRangeForTextContainer: container];
      for (index = glyphs.location; index < NSMaxRange(glyphs);)
        {
          NSRange line;
          NSRect rect = [layout lineFragmentUsedRectForGlyphAtIndex: index
                                                   effectiveRange: &line];

          if (NSWidth(rect) > 0)
            {
              rect.origin.x += NSMinX(textRect);
              rect.origin.y = [self isFlipped]
                ? NSMinY(textRect) + NSMinY(rect)
                : NSMaxY(textRect) - NSMaxY(rect);
              rect = NSInsetRect(rect, -inset / 2, -inset / 4);
              [background appendBezierPathWithRect:
                NSIntersectionRect(rect, bounds)];
            }
          index = NSMaxRange(line);
        }
      /* Fill once so padding shared by adjacent lines stays translucent. */
      [background setWindingRule: NSNonZeroWindingRule];
      [[NSColor colorWithCalibratedWhite: 0 alpha: 0.75] set];
      [background fill];
      RELEASE(container);
      RELEASE(layout);
      RELEASE(storage);
      [subtitle drawWithRect: textRect
                    options: NSStringDrawingUsesLineFragmentOrigin
                 attributes: attributes];
      RELEASE(style);
    }
}

- (BOOL) setup
{
  NSMovie *movie = [self movie];

  if (movie != nil)
    {
      NSURL *url = [movie URL];

      if (url != nil)
	{
          unsigned int i;
	  const char *path = [[url path] UTF8String];

	  NSDebugLog(@"[Info] Opening file: %s | Timestamp: %ld", path, av_gettime());
	  avformat_network_init();
	  if (avformat_open_input(&_formatCtx, path, NULL, NULL) != 0)
	    {
	      NSDebugLog(@"[Error] Could not open file: %s | Timestamp: %ld", path, av_gettime());
	      return NO;
	    }

	  if (avformat_find_stream_info(_formatCtx, NULL) < 0)
	    {
	      NSDebugLog(@"[Error] Could not find stream info. | Timestamp: %ld", av_gettime());
	      avformat_close_input(&_formatCtx);
	      return NO;
	    }

	  _videoStreamIndex = -1;
	  for (i = 0; i < _formatCtx->nb_streams; i++)
	    {
	      if (_formatCtx->streams[i]->codecpar->codec_type == AVMEDIA_TYPE_VIDEO)
		{
		  _stream = _formatCtx->streams[i];
		  _videoStreamIndex = i;
		  break;
		}
	    }

	  _audioStreamIndex = -1;
	  for (i = 0; i < _formatCtx->nb_streams; i++)
	    {
	      if (_formatCtx->streams[i]->codecpar->codec_type == AVMEDIA_TYPE_AUDIO)
		{
		  _audioStreamIndex = i;
		  break;
		}
	    }

	  // Video stream...
	  if (_videoStreamIndex == -1)
	    {
	      NSDebugLog(@"[Info] No video stream found. | Timestamp: %ld", av_gettime());
	    }
	  else
	    {
	      [self prepareWithFormatContext: _formatCtx
				 streamIndex: _videoStreamIndex];
	    }

	  // Audio stream...
	  if (_audioStreamIndex == -1) // if we do have an audio stream, initialize it... otherwise log it
	    {
	      NSDebugLog(@"[Info] No audio stream found. | Timestamp: %ld", av_gettime());
	    }
	  else
	    {
              if (_videoStreamIndex < 0)
                {
                  _stream = _formatCtx->streams[_audioStreamIndex];
                  _timeBase = _stream->time_base;
                }
	      [_audioPlayer prepareWithFormatContext: _formatCtx
					 streamIndex: _audioStreamIndex];
	    }

	  // Video and Audio stream not present...
	  if (_videoStreamIndex == -1 && _audioStreamIndex == -1)
	    {
	      NSDebugLog(@"[Error] No video or audio stream detected, exiting");
	      avformat_close_input(&_formatCtx);
	      return NO;
	    }
          [_audioPlayer prepareSubtitlesWithFormatContext: _formatCtx];
	}
    }

  return YES;
}

- (void) loop
{
  if (_formatCtx != NULL)
    {
      AVPacket packet;
      int64_t i = 0;
      BOOL reachedEnd = NO;

      while (YES)
	{
	  NSUInteger queuedVideoPackets = 0;
	  NSUInteger queuedAudioPackets = 0;

	  // Check if we should stop feeding
	  if ([[NSThread currentThread] isCancelled])
	    {
	      break;
	    }

	  /*
	   * Keep the demuxer close to the playback position.  Reading the
	   * remainder of the file into packet queues makes seek operations look
	   * sequential and leaves a large amount of stale data to discard.
	   */
	  [_videoPacketsLock lock];
	  queuedVideoPackets = [_videoPackets count];
	  [_videoPacketsLock unlock];
	  if (_audioPlayer != nil)
	    {
	      queuedAudioPackets = [_audioPlayer queuedPacketCount];
	    }
	  if (queuedVideoPackets >= BUFFER_SIZE || queuedAudioPackets >= BUFFER_SIZE)
	    {
	      usleep(10000);
	      continue;
	    }

	  if (av_read_frame(_formatCtx, &packet) < 0)
	    {
	      reachedEnd = YES;
	      break;
	    }

          // Cancellation may have arrived while av_read_frame was blocked.
          if ([[NSThread currentThread] isCancelled])
            {
              av_packet_unref(&packet);
              break;
            }

	  if (packet.stream_index == _videoStreamIndex)
	    {
	      [self submitPacket: &packet];
	    }

	  if (packet.stream_index == _audioStreamIndex)
	    {
	      [_audioPlayer submitPacket: &packet];
	    }

	  [_audioPlayer submitSubtitlePacket: &packet];

	  av_packet_unref(&packet);
	  i++;
	}

      if (reachedEnd)
	{
	  _reachedEOF = YES;
	  NSDebugLog(@"[GSMovieView] Reached end of stream, frames read: %ld | Timestamp: %ld", i, av_gettime());
	}
    }
}

- (void) close
{
  [_audioPlayer prepareSubtitlesWithFormatContext: NULL];
  if (_formatCtx != NULL)
    {
      avformat_close_input(&_formatCtx);
    }
}

- (void) feed
{
  if (_formatCtx != NULL)
    {
      [self loop];
      // DON'T close the format context here - keep it open for restart capability
      // [self close];
      NSDebugLog(@"[GSMovieView] Feed thread finished, format context remains open for restart | Timestamp: %ld", av_gettime());
    }
}

- (void)prepareWithFormatContext: (AVFormatContext *)formatCtx streamIndex: (int)videoStreamIndex
{
  AVStream *videoStream = formatCtx->streams[videoStreamIndex];
  AVCodecParameters *videoPar = videoStream->codecpar;
  const AVCodec *videoCodec = avcodec_find_decoder(videoPar->codec_id);
  AVRational fr = videoStream->avg_frame_rate;

  _stream = videoStream;
  _fps = av_q2d(fr);
  if (!videoCodec)
    {
      NSDebugLog(@"[Error] Unsupported video codec. | Timestamp: %ld", av_gettime());
      return;
    }

  _videoCodecCtx = avcodec_alloc_context3(videoCodec);
  avcodec_parameters_to_context(_videoCodecCtx, videoPar);
  if (avcodec_open2(_videoCodecCtx, videoCodec, NULL) < 0)
    {
      NSDebugLog(@"[Error] Failed to open video codec. | Timestamp: %ld", av_gettime());
      return;
    }

  // Configure the codec...
  _videoCodecCtx->thread_count = 4;
  _videoCodecCtx->thread_type = FF_THREAD_FRAME;
  _videoFrame = av_frame_alloc();
  _swsCtx = sws_getContext(videoPar->width,
			   videoPar->height,
			   _videoCodecCtx->pix_fmt,
			   videoPar->width,
			   videoPar->height,
			   AV_PIX_FMT_RGB24,
			   SWS_BILINEAR,
			   NULL, NULL, NULL);

  _timeBase = formatCtx->streams[videoStreamIndex]->time_base;
  _videoPackets = [[NSMutableArray alloc] init];
  _flags.playing = NO;
  _started = NO;
  _videoClockStartTime = 0;
  _videoClockStartPTS = 0;
  _frameCount = 0;
}

- (void) setPlaying: (BOOL)f
{
  _flags.playing = f;
}

- (void)submitPacket: (AVPacket *)packet
{
  NSDictionary *dict = NSDictionaryFromAVPacket(packet);
  [_videoPacketsLock lock];
  [_videoPackets addObject: dict];
  [_videoPacketsLock unlock];
}

- (void)videoThreadEntry
{
  while (_flags.playing && ![[NSThread currentThread] isCancelled])
    {
      // Create pool...
      CREATE_AUTORELEASE_POOL(pool);
      {
	NSDictionary *dict = nil;

	// Pop the video packet off _videoPackets, sync on
	// the array.
	[_videoPacketsLock lock];
	if ([_videoPackets count] > 0)
	  {
	    dict = RETAIN([_videoPackets objectAtIndex: 0]);
	    [_videoPackets removeObjectAtIndex: 0];
	  }
	[_videoPacketsLock unlock];

	// If the dict is present and audio is started, we can sync to audio clock.
	// If audio is not available, we fall back to system time
	if (!_started && dict)
	  {
	    _started = YES;
	  }

	// If dict is not nil, decode it and get the frame...
	if (dict)
	  {
	    AVPacket packet = AVPacketFromNSDictionary(dict);

	    // Calculate video timing based on audio clock
            int64_t packetPTS = packet.pts != AV_NOPTS_VALUE
              ? packet.pts : packet.dts;
            int64_t packetTime = packetPTS != AV_NOPTS_VALUE
              ? av_rescale_q(packetPTS, _timeBase, AV_TIME_BASE_Q)
              : [self getCurrentTimestamp];
	    int64_t referenceTime;
	    int64_t delay;

            /* A backward seek lands on a keyframe. Decode every preroll
             * packet to preserve reference frames, without pacing it. */
            if (_resumeTime != AV_NOPTS_VALUE && packetTime < _resumeTime)
              {
                [self decodePacket: &packet];
                RELEASE(dict);
                RELEASE(pool);
                continue;
              }

	    // Use audio clock as master if audio is available and started
	    if (_audioPlayer && [_audioPlayer isAudioStarted])
	      {
		referenceTime = [_audioPlayer currentPlaybackTime];
		delay = packetTime - referenceTime;

		// Sanity check - if delay is extremely large, audio clock might be wrong
		if (delay > 5000000 || delay < -5000000) // More than 5 seconds off
		  {
		    NSDebugLog(@"[GSMovieView] Audio clock seems incorrect (delay: %ld us), falling back to system time\r", delay);
		    if (_videoClockStartTime == 0)
		      {
			_videoClockStartTime = av_gettime();
			_videoClockStartPTS = packetTime;
		      }
		    referenceTime = _videoClockStartPTS + (av_gettime() - _videoClockStartTime);
		    delay = packetTime - referenceTime;
		  }

		// Debug: Log audio synchronization details
		if (packet.pts % 30 == 0) // Log every 30th frame to avoid spam
		  {
		    NSDebugLog(@"[GSMovieView] Audio sync - PTS: %ld, AudioTime: %ld, Delay: %ld us\r",
			  packetTime, referenceTime, delay);
		  }
	      }
	    else
	      {
		// Fall back to system time if no audio
		if (_videoClockStartTime == 0)
		  {
		    _videoClockStartTime = av_gettime();
		    _videoClockStartPTS = packetTime;
		  }
		referenceTime = _videoClockStartPTS + (av_gettime() - _videoClockStartTime);
		delay = packetTime - referenceTime;

		// Debug: Log system time synchronization
		if (packet.pts % 30 == 0) // Log every 30th frame to avoid spam
		  {
		    NSDebugLog(@"[GSMovieView] System sync - PTS: %ld, SysTime: %ld, Delay: %ld us\n",
			  packetTime, referenceTime, delay);
		  }
	      }

            if (_statusField != nil || _positionField != nil)
              {
                NSDictionary *fields = [NSDictionary dictionaryWithObjectsAndKeys:
                  [NSString stringWithFormat: @"Rendering video frame PTS: %ld | Delay: %ld us",
                    packet.pts, delay], @"status",
                  [NSNumber numberWithDouble: [self currentPosition]], @"position",
                  [NSNumber numberWithUnsignedInteger: _frameGeneration], @"generation",
                  nil];
                [self performSelectorOnMainThread: @selector(updatePlaybackFields:)
                                       withObject: fields
                                    waitUntilDone: NO];
              }

	    // Show status on the command line...
	    NSString *syncSource = (_audioPlayer && [_audioPlayer isAudioStarted]) ? @"Audio Clock" : @"System Time";
	    NSDebugLog(@"[GSMovieView] Rendering video frame PTS: %ld | Delay: %ld us | Sync: %s\r",
		    packet.pts, delay, [syncSource UTF8String]);

	    // More tolerant timing thresholds to ensure video displays
	    // Be extra lenient during startup (first 100 frames)
	    _frameCount++;

	    int64_t delayThreshold = (_frameCount < 100) ? 100000 : 50000; // 100ms during startup, then 50ms
	    int64_t dropThreshold = (_frameCount < 100) ? 500000 : 200000; // 500ms during startup, then 200ms

	    if (delay > delayThreshold)
	      {
		// Only delay if we're significantly ahead
		while (delay > 0 && ![[NSThread currentThread] isCancelled])
                  {
                    useconds_t interval = (useconds_t)MIN(delay, 10000);
                    usleep(interval);
                    delay -= interval;
                  }
		NSDebugLog(@"[GSMovieView] Delaying frame by %ld us (frame #%d)\r", delay, _frameCount);
	      }
	    else if (delay < -dropThreshold)
	      {
		NSDebugLog(@"[GSMovieView] Dropping frame - %ld us behind (threshold: %ld us, frame #%d)\r",
		      -delay, dropThreshold, _frameCount);
		RELEASE(dict);
		continue; // Skip this frame to catch up
	      }
	    else
	      {
		// Normal case - display the frame without delay
		if (packet.pts % 60 == 0) // Log every 60th frame
		  {
		    NSDebugLog(@"[GSMovieView] Displaying frame normally - delay: %ld us (frame #%d)\r", delay, _frameCount);
		  }
	      }

	    // Decode the packet, display it and play the sound...
	    if (![[NSThread currentThread] isCancelled])
              [self decodePacket: &packet];
	    RELEASE(dict);
	  }
      }
      RELEASE(pool);
    }
}

- (void) renderFrame: (AVFrame *)videoFrame
{
  AVFrame *rgbFrame;
  int width = _videoCodecCtx->width;
  int height = _videoCodecCtx->height;
  int row;

  // libswscale's SIMD converters need aligned, padded output rows.
  // A tightly packed width * height * 3 allocation can be overrun for
  // widths such as 632. Let libavutil provide the required padding.
  rgbFrame = av_frame_alloc();
  if (rgbFrame == NULL)
    return;
  rgbFrame->format = AV_PIX_FMT_RGB24;
  rgbFrame->width = width;
  rgbFrame->height = height;
  if (av_frame_get_buffer(rgbFrame, 32) < 0)
    {
      av_frame_free(&rgbFrame);
      return;
    }

  if (sws_scale(_swsCtx,
	    (const uint8_t * const *)videoFrame->data,
	    videoFrame->linesize,
	    0,
	    height,
	    rgbFrame->data,
	    rgbFrame->linesize) != height)
    {
      av_frame_free(&rgbFrame);
      return;
    }

  // Create bitmap with NULL planes so it allocates its own memory
  NSBitmapImageRep *bitmap = [[NSBitmapImageRep alloc]
				   initWithBitmapDataPlanes: NULL
						 pixelsWide: width
						 pixelsHigh: height
					      bitsPerSample: 8
					    samplesPerPixel: 3
						   hasAlpha: NO
						   isPlanar: NO
					     colorSpaceName: NSCalibratedRGBColorSpace
						bytesPerRow: width * 3
					       bitsPerPixel: 24];

  // Copy our data into the bitmap's own memory
  unsigned char *bitmapData = [bitmap bitmapData];
  if (bitmapData == NULL)
    {
      RELEASE(bitmap);
      av_frame_free(&rgbFrame);
      return;
    }
  for (row = 0; row < height; row++)
    memcpy(bitmapData + row * [bitmap bytesPerRow],
           rgbFrame->data[0] + row * rgbFrame->linesize[0], width * 3);

  NSImage *image = [[NSImage alloc] initWithSize: NSMakeSize(width, height)];
  NSDictionary *frameInfo;
  [image addRepresentation: bitmap];
  frameInfo = [NSDictionary dictionaryWithObjectsAndKeys:
			      image, @"image",
			      [NSNumber numberWithUnsignedInteger: _frameGeneration], @"generation",
			      nil];
  [self performSelectorOnMainThread: @selector(updateImageForGeneration:)
			 withObject: frameInfo
		      waitUntilDone: NO];

  RELEASE(image);
  RELEASE(bitmap);
  av_frame_free(&rgbFrame);
}

- (void) decodePacket: (AVPacket *)packet
{
  if (!_videoCodecCtx || !_swsCtx)
    {
      return;
    }

  if (avcodec_send_packet(_videoCodecCtx, packet) < 0)
    {
      return;
    }

  if (packet->flags & AV_PKT_FLAG_CORRUPT)
    {
      NSDebugLog(@"Skipping corrupt video packet");
      return;
    }

  while (avcodec_receive_frame(_videoCodecCtx, _videoFrame) == 0)
    {
      int64_t pts = _videoFrame->best_effort_timestamp;
      if (pts == AV_NOPTS_VALUE)
        pts = packet->pts;
      if (_resumeTime != AV_NOPTS_VALUE && pts != AV_NOPTS_VALUE
          && av_rescale_q(pts, _timeBase, AV_TIME_BASE_Q) < _resumeTime)
        continue;
      if (pts != AV_NOPTS_VALUE)
        _lastPts = pts;
      [self renderFrame: _videoFrame];
    }
}

// Seeking methods
- (BOOL) seekToTime: (int64_t)timestamp
{
  if (!_formatCtx || !_stream)
    {
      return NO;
    }

  BOOL wasPlaying = [self isPlaying];

  // Stop playback first
  if (wasPlaying)
    {
      [self stop: nil];
    }

  _frameGeneration++;
  _resumeTime = AV_NOPTS_VALUE;

  // Seek in the shared demuxer using AV_TIME_BASE units.  A global seek keeps
  // the audio and video streams aligned and lets libavformat use container
  // indexes instead of treating the target as a video-stream-local timestamp.
  int result = avformat_seek_file(_formatCtx, -1, INT64_MIN, timestamp,
				  INT64_MAX, AVSEEK_FLAG_BACKWARD);

  if (result >= 0)
    {
      // Clear existing video packets
      [self _clearVideoPackets];

      // Reset codec state
      if (_videoCodecCtx)
	{
	  avcodec_flush_buffers(_videoCodecCtx);
	}
      if (_audioPlayer)
	{
	  [_audioPlayer seekToTime: timestamp];
	}

      [self setNeedsDisplay: YES];

      // Reset internal state
      _started = NO;
      _reachedEOF = NO;
      _videoClockStartTime = 0;
      _videoClockStartPTS = timestamp;
      _frameCount = 0;

      // Update _lastPts to reflect the requested seek position.
      _lastPts = av_rescale_q(timestamp, (AVRational){1, 1000000}, _timeBase);

      NSDebugLog(@"[GSMovieView] Seek to timestamp %ld successful\r", timestamp);
      return YES;
    }

  NSDebugLog(@"[GSMovieView] Seek to timestamp %ld failed", timestamp);
  return NO;
}

- (BOOL) seekToFrame: (int64_t)frameNumber
{
  if (!_formatCtx || !_stream || _fps <= 0.0)
    {
      return NO;
    }

  // Calculate timestamp from frame number
  int64_t timestamp = (int64_t)((double)frameNumber / _fps * 1000000.0);

  return [self seekToTime: timestamp];
}

- (BOOL) _seekPlaybackToTimeAfterStop: (int64_t)timestamp
{
  int result;

  if (!_formatCtx || !_stream)
    {
      return NO;
    }

  if (timestamp < 0)
    {
      timestamp = 0;
    }

  result = avformat_seek_file(_formatCtx, -1, INT64_MIN, timestamp,
			      INT64_MAX, AVSEEK_FLAG_BACKWARD);
  if (result < 0)
    {
      NSDebugLog(@"[GSMovieView] Stop seek to timestamp %ld failed", timestamp);
      return NO;
    }

  [self _clearVideoPackets];

  if (_videoCodecCtx)
    {
      avcodec_flush_buffers(_videoCodecCtx);
    }
  if (_audioPlayer)
    {
      [_audioPlayer seekToTime: timestamp];
      [_audioPlayer setNeedsRestart: NO];
    }

  _resumeTime = timestamp;
  _started = NO;
  _reachedEOF = NO;
  _videoClockStartTime = 0;
  _videoClockStartPTS = timestamp;
  _frameCount = 0;
  _lastPts = av_rescale_q(timestamp, (AVRational){1, 1000000}, _timeBase);

  NSDebugLog(@"[GSMovieView] Stop seek to timestamp %ld successful", timestamp);
  return YES;
}

- (int64_t) getCurrentTimestamp
{
  if (_videoStreamIndex < 0 && [_audioPlayer isAudioStarted])
    return [_audioPlayer currentPlaybackTime];
  if (_lastPts != AV_NOPTS_VALUE)
    {
      return av_rescale_q(_lastPts, _timeBase, (AVRational){1, 1000000});
    }
  return 0;
}

- (int64_t) getDuration
{
  if (_formatCtx && _formatCtx->duration != AV_NOPTS_VALUE)
    {
      return _formatCtx->duration;
    }
  else if (_stream && _stream->duration != AV_NOPTS_VALUE)
    {
      return av_rescale_q(_stream->duration, _timeBase, (AVRational){1, 1000000});
    }
  return 0;
}

- (double) currentPosition
{
  return (double) ((double)[self getCurrentTimestamp] / (double)[self getDuration]);
}

- (void) displayCurrentFrame
{
  if (!_formatCtx)
    {
      return;
    }

  [self stop: nil];

  // Read and decode a single frame to display
  AVPacket packet;
  while (av_read_frame(_formatCtx, &packet) >= 0)
    {
      [_audioPlayer submitSubtitlePacket: &packet];
      if (packet.stream_index == _videoStreamIndex)
	{
	  [self decodePacket: &packet];
	  av_packet_unref(&packet);
	  break; // Only process one video frame
	}
      av_packet_unref(&packet);
    }
}


- (void) _subtitleTimerFired: (NSTimer *)timer
{
  if (!_flags.playing)
    {
      [timer invalidate];
      DESTROY(_subtitleTimer);
    }
  [self setNeedsDisplay: YES];
}

- (void) _startSubtitleTimer
{
  if (_flags.playing && !_subtitleTimer
      && [_audioPlayer subtitleStreamIndex] >= 0)
    _subtitleTimer = RETAIN([NSTimer scheduledTimerWithTimeInterval: 0.05
      target: self selector: @selector(_subtitleTimerFired:) userInfo: nil repeats: YES]);
}

- (NSArray *) subtitleStreams
{
  return [_audioPlayer subtitleStreams];
}

- (int) subtitleStreamIndex
{
  return [_audioPlayer subtitleStreamIndex];
}

- (BOOL) setSubtitleStreamIndex: (int)index
{
  BOOL wasPlaying = [self isPlaying];
  int64_t position = [self getCurrentTimestamp];
  if (wasPlaying) [self stop: nil];
  BOOL selected = [_audioPlayer setSubtitleStreamIndex: index];
  /* Refill the demuxer queues so a newly selected track is not skipped by
   * packets already read ahead. */
  if (selected && _formatCtx) [self seekToTime: position];
  [self setNeedsDisplay: YES];
  if (wasPlaying) [self start: nil];
  return selected;
}

- (NSString *) currentSubtitleText
{
  if ([_audioPlayer subtitleStreamIndex] < 0) return @"";
  int64_t timestamp = [self isUsingSynchronizedAudio]
    ? [_audioPlayer currentPlaybackTime] : [self getCurrentTimestamp];
  return [_audioPlayer subtitleTextAtTime: timestamp];
}

// Playback status
- (NSString *) playbackStatus
{
  int64_t currentTime = [self getCurrentTimestamp];
  int64_t duration = [self getDuration];
  double currentSeconds = (double)currentTime / 1000000.0;
  double totalSeconds = (double)duration / 1000000.0;

  return [NSString stringWithFormat: @"Time: %.2f/%.2f sec | FPS: %.2f | Playing: %@",
		   currentSeconds, totalSeconds, _fps, [self isPlaying] ? @"YES" : @"NO"];
}

// Synchronization monitoring
- (BOOL) isUsingSynchronizedAudio
{
  return (_audioPlayer && [_audioPlayer isAudioStarted]);
}

- (NSString *) synchronizationStatus
{
  if ([self isUsingSynchronizedAudio])
    {
      int64_t audioTime = [_audioPlayer currentPlaybackTime];
      return [NSString stringWithFormat: @"Audio Clock Sync: %ld us", audioTime];
    }

  return @"System Time Sync (No Audio)";
}

// Emergency cleanup (use with caution)
- (void) forceStop
{
  [self stop: nil];
  [self _stopFeed];
  [_subtitleTimer invalidate];
  DESTROY(_subtitleTimer);
  [_audioPlayer flushSubtitles];
  [self setNeedsDisplay: YES];
}

// Time stretching support
- (float) audioPlaybackRate
{
  if (_audioPlayer)
    {
      return [_audioPlayer playbackRate];
    }
  return 1.0f;
}

- (void) setAudioPlaybackRate: (float)rate
{
  if (_audioPlayer)
    {
      [_audioPlayer setPlaybackRate: rate];
      NSDebugLog(@"[GSMovieView] Set audio playback rate to %.2f", rate);
    }
  else
    {
      NSDebugLog(@"[GSMovieView] Cannot set audio playback rate - no audio player");
    }
}

@end
