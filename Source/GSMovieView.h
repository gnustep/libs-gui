/** <title>NSMovieView</title>

   <abstract>Movie view with audio clock-driven synchronization</abstract>

   This subclass of NSMovieView implements video playback synchronized to
   the audio clock provided by GSAudioPlayer. When audio is present, video
   frames are synchronized to the audio timeline. When no audio is available,
   the implementation falls back to system time-based synchronization.

   Copyright <copy>(C) 2003 Free Software Foundation, Inc.</copy>

   Author: Gregory John Casamento <greg.casamento@gmail.com>
   Date: May 2025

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

#ifndef _GNUstep_H_GSMovieView
#define _GNUstep_H_GSMovieView

#import "config.h"
#import "AppKit/NSMovieView.h"

#ifdef HAVE_LIBAVCODEC_AVCODEC_H
#include <ao/ao.h>
#include <unistd.h>

/* FFmpeg headers */
#include <libavcodec/avcodec.h>
#include <libavformat/avformat.h>
#include <libavutil/imgutils.h>
#include <libavutil/time.h>
#include <libswscale/swscale.h>
#include <libswresample/swresample.h>
#endif /* HAVE_LIBAVCODEC_AVCODEC_H */

@class NSImage;
@class NSLock;
@class NSRecursiveLock;
@class NSTimer;
@class NSTextField;
@class GSAudioPlayer;

APPKIT_EXPORT_CLASS
@interface GSMovieView : NSMovieView
{
  NSMutableArray *_videoPackets;
  NSLock *_videoPacketsLock;
  NSRecursiveLock *_stateLock;
  NSThread *_videoThread;
  NSThread *_feedThread;
  NSImage *_currentFrame;
  NSString *_statusString;
  GSAudioPlayer *_audioPlayer;

  AVCodecContext *_videoCodecCtx;
  AVFrame *_videoFrame;
  AVFormatContext *_formatCtx;
  AVStream *_stream;
  struct SwsContext *_swsCtx;
  AVRational _timeBase;

  BOOL _running; // is the loop currently running...
  BOOL _started; // has the video started...
  BOOL _reachedEOF; // has the demuxer reached end-of-file...
  int _videoStreamIndex;
  int _audioStreamIndex;
  int64_t _lastPts;
  int64_t _videoClockStartTime;
  int64_t _videoClockStartPTS;
  int _frameCount;
  NSUInteger _frameGeneration;
  CGFloat _fps;
  NSTimer *_subtitleTimer;
  int64_t _resumeTime; /* Decode keyframe preroll without presenting it. */
}

// Initialization...
- (void) prepareWithFormatContext: (AVFormatContext *)formatCtx
                      streamIndex: (int)videoStreamIndex;

// Submit packets...
- (void) submitPacket: (AVPacket *)packet;
- (void) decodePacket: (AVPacket *)packet;

// Main loop to process packets...
- (void) renderFrame: (AVFrame *)videoFrame;
- (void) feed;
- (BOOL) setup;
- (void) loop;
- (void) close;

// Seeking methods
- (BOOL) seekToTime: (int64_t)timestamp;
- (BOOL) seekToFrame: (int64_t)frameNumber;
- (int64_t) getCurrentTimestamp;
- (int64_t) getDuration;
- (void) displayCurrentFrame;

/* Embedded text subtitles; indices are demuxer stream indices, -1 disables.
 * See GSAudioPlayer for the stream dictionary keys. */
- (NSArray *) subtitleStreams;
- (int) subtitleStreamIndex;
- (BOOL) setSubtitleStreamIndex: (int)index;
- (NSString *) currentSubtitleText;

// Playback status
- (NSString *) playbackStatus;

// Synchronization monitoring
- (BOOL) isUsingSynchronizedAudio;
- (NSString *) synchronizationStatus;

// Emergency cleanup (use with caution)
- (void) forceStop;

// Time stretching support
- (float) audioPlaybackRate;
- (void) setAudioPlaybackRate: (float)rate; // 0.5 to 2.0, 1.0 = normal speed

@end

#endif /* _GNUstep_H_GSMovieView */
