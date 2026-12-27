/** <title>GSAudioPlayer</title>

    <abstract>Audio player with master clock functionality for GSMovieView</abstract>

    This audio player serves as the master clock for audio-video synchronization
    in GSMovieView. The audio clock is updated during playback and is used by
    the video thread to synchronize video frame presentation.

    Copyright <copy>(C) 2025 Free Software Foundation, Inc.</copy>

    Author: Gregory Casamento <greg.casamento@gmail.com>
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

#import "GSAudioPlayer.h"
#import "GSAVUtils.h"

#import <Foundation/NSLock.h>
#include <libavcodec/codec_desc.h>

#define BUFFER_SIZE 2048

#include <libavutil/version.h>

#if LIBAVUTIL_VERSION_MAJOR >= 57
#define GS_HAVE_FFMPEG_CH_LAYOUT 1
#else
#define GS_HAVE_FFMPEG_CH_LAYOUT 0
#endif

#if !GS_HAVE_FFMPEG_CH_LAYOUT
static uint64_t
GSInputChannelLayout(AVCodecContext *codecCtx)
{
  uint64_t layout = codecCtx->channel_layout;
  if (layout == 0)
    {
      layout = av_get_default_channel_layout(codecCtx->channels);
    }
  return layout;
}
#endif

@implementation GSAudioPlayer
- (instancetype) init
{
  self = [super init];
  if (self != nil)
    {
      _audioPacketsLock = [[NSLock alloc] init];
      _stateLock = [[NSRecursiveLock alloc] init];
      _subtitleLock = [[NSLock alloc] init];
      _subtitleCues = [[NSMutableArray alloc] init];
      _volume = 1.0;
      [self reset];
    }
  return self;
}

- (void)dealloc
{
  [self reset];
  DESTROY(_audioPackets);
  DESTROY(_subtitleLock);
  DESTROY(_subtitleCues);
  DESTROY(_audioPacketsLock);
  DESTROY(_stateLock);
  [super dealloc];
}

- (void) reset
{
  [self stop];
  [self prepareSubtitlesWithFormatContext: NULL];
  [self cleanupTimeStretching];

  if (_audioFrame)
    {
      av_frame_free(&_audioFrame);
    }

  if (_audioCodecCtx)
    {
      avcodec_free_context(&_audioCodecCtx);
    }

  if (_swrCtx)
    {
      swr_free(&_swrCtx);
    }

  if (_audioBuffer)
    {
      free(_audioBuffer);
      _audioBuffer = NULL;
      _audioBufferSize = 0;
    }

  if (_aoDev)
    {
      ao_close(_aoDev);
      _aoDev = NULL;
    }

  RELEASE(_audioPackets);

  ao_shutdown();

  // Reset all ivars...
  _audioPackets = [[NSMutableArray alloc] initWithCapacity: BUFFER_SIZE];
  _audioThread = nil;

  _formatCtx = NULL;
  _stream = NULL;
  _audioCodecCtx = NULL;
  _audioFrame = NULL;
  _swrCtx = NULL;
  _audioClock = 0;
  _audioStartPTS = 0;
  _flags.playing = NO;
  _playbackRate = 1.0;
  _flags.started = NO;
  _loopMode = NSQTMovieNormalPlayback;

  // Initialize new variables for proper pause/resume handling
  _flags.reachedEOF = NO;
  _lastPosition = 0;
  _resumeTime = AV_NOPTS_VALUE;

  // Initialize reusable audio buffer
  _audioBuffer = NULL;
  _audioBufferSize = 0;

  // Initialize time stretching components
  _stretchSwrCtx = NULL;
  _stretchedFrame = NULL;
}

- (void) setPlaying: (BOOL)f
{
  _flags.playing = f;
}

- (BOOL) isPlaying
{
  return _flags.playing;
}

- (NSQTMovieLoopMode) loopMode
{
  return _loopMode;
}

- (void) setLoopMode: (NSQTMovieLoopMode)mode
{
  _loopMode = mode;
}

- (void) prepareWithFormatContext: (AVFormatContext *)formatCtx
		      streamIndex: (int)audioStreamIndex
{
  ao_initialize();
  int driver = ao_default_driver_id();
  int out_channels = 2;

  _formatCtx = formatCtx;
  _audioStreamIndex = audioStreamIndex;

  AVStream *audioStream = formatCtx->streams[_audioStreamIndex];
  AVCodecParameters *audioPar = audioStream->codecpar;
  const AVCodec *audioCodec = avcodec_find_decoder(audioPar->codec_id);

  _stream = audioStream;

  if (!audioCodec)
    {
      NSDebugLog(@"Audio codec not found.");
      return;
    }

  if (_audioCodecCtx != NULL)
    {
      NSDebugLog(@"Audio codec already initialized");
      return;
    }

  _audioCodecCtx = avcodec_alloc_context3(audioCodec);
  if (_audioCodecCtx == NULL)
    {
      return;
    }

  avcodec_parameters_to_context(_audioCodecCtx, audioPar);

  if (avcodec_open2(_audioCodecCtx, audioCodec, NULL) < 0)
    {
      NSDebugLog(@"Failed to open audio codec.");
      if (_audioCodecCtx != NULL)
	{
	  avcodec_free_context(&_audioCodecCtx);
	}

      return;
    }

  _audioFrame = av_frame_alloc();
  if (_audioFrame == NULL)
    {
      return;
    }

#if GS_HAVE_FFMPEG_CH_LAYOUT
  swr_alloc_set_opts2(&_swrCtx,
          &(AVChannelLayout){ .order = AV_CHANNEL_ORDER_NATIVE,
        .nb_channels = out_channels,
        .u.mask = AV_CH_LAYOUT_STEREO },
          AV_SAMPLE_FMT_S16,
          _audioCodecCtx->sample_rate,
          &_audioCodecCtx->ch_layout,
          _audioCodecCtx->sample_fmt,
          _audioCodecCtx->sample_rate,
          0, NULL);
#else
  _swrCtx = swr_alloc_set_opts(_swrCtx,
             AV_CH_LAYOUT_STEREO,
             AV_SAMPLE_FMT_S16,
             _audioCodecCtx->sample_rate,
             GSInputChannelLayout(_audioCodecCtx),
             _audioCodecCtx->sample_fmt,
             _audioCodecCtx->sample_rate,
             0,
             NULL);
#endif
  int r = swr_init(_swrCtx);
  if (r == 0)
    {
      NSDebugLog(@"[GSAudioPlayer] WARNING: swr_init returned 0");
    }

  memset(&_aoFmt, 0, sizeof(ao_sample_format));
  _aoFmt.bits = 16;
  _aoFmt.channels = out_channels;
  _aoFmt.rate = _audioCodecCtx->sample_rate;
  _aoFmt.byte_format = AO_FMT_NATIVE;

  // Configure audio device options for better buffering to reduce skipping
  ao_option *options = NULL;

  // Set buffer size to reduce skipping (in bytes)
  // Calculate buffer for about 100ms of audio
  int bufferSamples = _audioCodecCtx->sample_rate / 10; // 100ms
  int bufferSize = bufferSamples * out_channels * 2; // 16-bit stereo

  ao_append_option(&options, "buffer_time", "100000"); // 100ms in microseconds

  NSDebugLog(@"[GSAudioPlayer] Initializing audio: %d Hz, %d channels, buffer size: %d bytes",
	_audioCodecCtx->sample_rate, out_channels, bufferSize);

  _aoDev = ao_open_live(driver, &_aoFmt, options);
  if (_aoDev == NULL)
    {
      NSDebugLog(@"[GSAudioPlayer] Failed to open audio device");
      ao_free_options(options);
      return;
    }

  ao_free_options(options);
  _timeBase = formatCtx->streams[_audioStreamIndex]->time_base;
  _audioClock = 0;
  _audioStartPTS = 0;

  // Initialize time stretching for sample rate changes
  if (![self initializeTimeStretching])
    {
      NSDebugLog(@"[GSAudioPlayer] Warning: Failed to initialize time stretching");
    }
}

- (void)audioThreadEntry
{
  int64_t audioStartTime = 0;
  int64_t totalSamplesPlayed = 0;

  while (_flags.playing && ![[NSThread currentThread] isCancelled])
    {
      // create pool...
      CREATE_AUTORELEASE_POOL(pool);
      {
	NSDictionary *dict = nil;

	[_audioPacketsLock lock];
	if ([_audioPackets count] > 0)
	  {
	    dict = RETAIN([_audioPackets objectAtIndex: 0]);
	    [_audioPackets removeObjectAtIndex: 0];
	  }
	[_audioPacketsLock unlock];

	if (dict)
	  {
	    AVPacket packet = AVPacketFromNSDictionary(dict);
	    int64_t packetTime;

	    if (packet.pts != AV_NOPTS_VALUE || packet.dts != AV_NOPTS_VALUE)
	      {
		int64_t pts = packet.pts != AV_NOPTS_VALUE ? packet.pts : packet.dts;
		packetTime = av_rescale_q(pts,
					  _timeBase,
					  (AVRational){1, 1000000});
	      }
	    else
	      {
		packetTime = _lastPosition;
	      }

	    if (_resumeTime != AV_NOPTS_VALUE)
              packetTime = MAX(packetTime, _resumeTime);

	    if (!_flags.started)
	      {
		audioStartTime = av_gettime();
		totalSamplesPlayed = 0;
		_audioStartPTS = packetTime;
		_audioClock = _audioStartPTS;
		_flags.started = YES;
		NSDebugLog(@"[GSAudioPlayer] Audio playback started | Timestamp: %ld", audioStartTime);
	      }

	    // Calculate expected playback time based on samples played
	    int64_t expectedTime = audioStartTime + (totalSamplesPlayed * 1000000LL / _audioCodecCtx->sample_rate);
	    int64_t currentTime = av_gettime();

	    // Only delay if we're ahead of schedule by more than 5ms to reduce skipping
	    int64_t timingError = expectedTime - currentTime;
	    if (timingError > 5000) // 5ms threshold
	      {
		while (timingError > 0 && ![[NSThread currentThread] isCancelled])
                  {
                    useconds_t interval = (useconds_t)MIN(timingError, 10000);
                    usleep(interval);
                    timingError -= interval;
                  }
	      }

	    // Update audio clock for video synchronization
	    // The audio clock represents the actual time of the audio currently being played
	    _audioClock = _audioStartPTS + (totalSamplesPlayed * 1000000LL / _audioCodecCtx->sample_rate);

	    // Debug logging for audio clock updates (reduced frequency)
	    if (totalSamplesPlayed % (_audioCodecCtx->sample_rate / 4) == 0) // Log 4 times per second
	      {
		NSDebugLog(@"[GSAudioPlayer] Audio clock: %ld | PTS: %ld | Samples: %ld | Timing error: %ld us\n",
			   _audioClock, packet.pts, totalSamplesPlayed, timingError);
	      }

	    // Decode and play the packet
	    int samplesDecoded = [[NSThread currentThread] isCancelled]
              ? 0 : [self decodePacket: &packet];
	    totalSamplesPlayed += samplesDecoded;

	    RELEASE(dict);
	  }
	else
	  {
	    // No packets available - wait a bit longer to avoid busy waiting
	    usleep(5000); // 5ms
	  }
      }
      RELEASE(pool);
    }
}

- (int) decodePacket: (AVPacket *)packet
{
  int totalSamples = 0;

  if (!_audioCodecCtx || !_swrCtx || !_aoDev)
    {
      return 0;
    }

  if (avcodec_send_packet(_audioCodecCtx, packet) < 0)
    {
      return 0;
    }

  if (packet->flags & AV_PKT_FLAG_CORRUPT)
    {
      NSDebugLog(@"Skipping corrupt audio packet");
      return 0;
    }

  while (avcodec_receive_frame(_audioCodecCtx, _audioFrame) == 0)
    {
      AVFrame *frameToProcess = _audioFrame;
      int processedSampleRate = _audioCodecCtx->sample_rate;
      int64_t frameTime = _audioFrame->best_effort_timestamp;
      int64_t skipTime = 0;

      if (frameTime == AV_NOPTS_VALUE)
        frameTime = packet->pts != AV_NOPTS_VALUE ? packet->pts : packet->dts;
      if (_resumeTime != AV_NOPTS_VALUE && frameTime != AV_NOPTS_VALUE)
        {
          frameTime = av_rescale_q(frameTime, _timeBase, AV_TIME_BASE_Q);
          skipTime = MAX((int64_t)0, _resumeTime - frameTime);
          if (skipTime >= av_rescale(_audioFrame->nb_samples, 1000000,
                                    _audioCodecCtx->sample_rate))
            continue;
        }

      // Apply time stretching if rate is not 1.0
      if (_playbackRate != 1.0f && _stretchSwrCtx)
	{
	  // Calculate new sample rate for time stretching
	  int stretchedSampleRate = (int)(_audioCodecCtx->sample_rate / _playbackRate);

	  // Convert to stretched sample rate
	  int maxOutSamples = swr_get_out_samples(_stretchSwrCtx, _audioFrame->nb_samples);

	  if (!_stretchedFrame)
	    {
	      _stretchedFrame = av_frame_alloc();
	      if (_stretchedFrame != NULL)
		{
		  _stretchedFrame->format = AV_SAMPLE_FMT_S16;

#if GS_HAVE_FFMPEG_CH_LAYOUT
		  _stretchedFrame->ch_layout = _audioFrame->ch_layout;
#else
      _stretchedFrame->channel_layout = _audioFrame->channel_layout;
      _stretchedFrame->channels = _audioFrame->channels;
#endif

		  _stretchedFrame->sample_rate = stretchedSampleRate;
		}
	    }

	  _stretchedFrame->nb_samples = maxOutSamples;
	  av_frame_get_buffer(_stretchedFrame, 0);

	  int convertedSamples = swr_convert(_stretchSwrCtx,
					     _stretchedFrame->data, maxOutSamples,
					     (const uint8_t **)_audioFrame->data, _audioFrame->nb_samples);

	  if (convertedSamples > 0)
	    {
	      _stretchedFrame->nb_samples = convertedSamples;
	      frameToProcess = _stretchedFrame;
	      processedSampleRate = stretchedSampleRate;
	    }
	}

      int outSamples = frameToProcess->nb_samples;
      int outBytes = av_samples_get_buffer_size(NULL, 2, outSamples, AV_SAMPLE_FMT_S16, 1);

      // Ensure our reusable buffer is large enough
      if (_audioBufferSize < outBytes)
	{
	  if (_audioBuffer)
	    {
	      free(_audioBuffer);
	    }
	  _audioBuffer = (uint8_t *) malloc(outBytes);
	  if (_audioBuffer != NULL)
	    {
	      _audioBufferSize = outBytes;
	      NSDebugLog(@"[GSAudioPlayer] Allocated audio buffer: %d bytes", outBytes);
	    }
	  else
	    {
	      NSLog(@"[GSAudioPlayer] failed to allocate buffer: %d bytes", outBytes);
	    }
	}

      uint8_t *outPtrs[] = { _audioBuffer };

      int convertedSamples = swr_convert(_swrCtx, outPtrs, outSamples,
					 (const uint8_t **) frameToProcess->data,
					 outSamples);

      if (convertedSamples > 0)
	{
	  // Apply volume
	  int16_t *samples = (int16_t *)_audioBuffer;
	  int sampleCount = convertedSamples * 2; // stereo
          int i;

	  for (i = 0; i < sampleCount; ++i)
	    {
	      if ([self isMuted])
		{
		  samples[i] = 0;
		}
	      else
		{
		  samples[i] = (int16_t)(samples[i] * _volume);
		}
	    }

	  // Play the audio - this will block until the audio device is ready
	  int skipSamples = MIN(convertedSamples,
            av_rescale_rnd(skipTime, processedSampleRate,
                           1000000, AV_ROUND_UP));
          int playedSamples = convertedSamples - skipSamples;
          if (playedSamples > 0
              && ![[NSThread currentThread] isCancelled])
            ao_play(_aoDev, (char *)_audioBuffer
                    + skipSamples * 2 * sizeof(int16_t),
                    playedSamples * 2 * sizeof(int16_t));
          totalSamples += playedSamples;
	}

      // Unref stretched frame if we used it
      if (frameToProcess == _stretchedFrame)
	{
	  av_frame_unref(_stretchedFrame);
	}
    }

  return totalSamples;
}

- (void) submitPacket: (AVPacket *)packet
{
  NSDictionary *dict = NSDictionaryFromAVPacket(packet);
  [_audioPacketsLock lock];
  [_audioPackets addObject: dict];
  [_audioPacketsLock unlock];
}

- (NSUInteger) queuedPacketCount
{
  NSUInteger count;

  [_audioPacketsLock lock];
  count = [_audioPackets count];
  [_audioPacketsLock unlock];

  return count;
}

- (void) setNeedsRestart: (BOOL)f
{
  _flags.needsRestart = f;
}

- (void) _clearAudioPackets
{
  // Clear existing audio packets
  [_audioPacketsLock lock];
  [_audioPackets removeAllObjects];
  [_audioPacketsLock unlock];
}

- (void) start
{
  [_stateLock lock];
  if (_flags.playing)
    {
      NSDebugLog(@"[GSAudioPlayer] Already running, ignoring start request | Timestamp: %ld", av_gettime());
      [_stateLock unlock];
      return;
    }

  if (!_formatCtx || !_stream)
    {
      NSDebugLog(@"[GSAudioPlayer] Cannot start - no media loaded | Timestamp: %ld", av_gettime());
      [_stateLock unlock];
      return;
    }

  _flags.playing = YES;
  _flags.started = NO; // Reset for synchronization

  // Only restart from beginning if we reached EOF, not for pause/resume
  if (_flags.reachedEOF)
    {
      NSDebugLog(@"[GSAudioPlayer] Restarting from EOF, seeking to beginning | Timestamp: %ld", av_gettime());
      _flags.reachedEOF = NO;

      [self _clearAudioPackets];

      // Seek back to the beginning only for EOF
      if (av_seek_frame(_formatCtx, _audioStreamIndex, 0, AVSEEK_FLAG_BACKWARD) >= 0)
	{
	  NSDebugLog(@"[GSAudioPlayer] rewind successful");

	  // Reset codec state
	  if (_audioCodecCtx)
	    {
	      avcodec_flush_buffers(_audioCodecCtx);
	    }
	  _lastPosition = 0;
	  _resumeTime = AV_NOPTS_VALUE;
	}
      else
	{
	  NSDebugLog(@"[GSAudioPlayer] Failed to seek back to beginning for restart | Timestamp: %ld", av_gettime());
	}
    }
  else if (_flags.needsRestart)
    {
      // This is a regular pause/resume - don't seek, just clear buffers
      NSDebugLog(@"[GSAudioPlayer] Resuming from position %ld | Timestamp: %ld", _lastPosition, av_gettime());
      _flags.needsRestart = NO;

      [self _clearAudioPackets];

      // Reset codec state but maintain position
      if (_audioCodecCtx)
	{
	  avcodec_flush_buffers(_audioCodecCtx);
	}
    }

  // Start video processing thread
  if (_audioThread == nil || [_audioThread isFinished])
    {
      // Clean up old thread reference if it finished
      if (_audioThread && [_audioThread isFinished])
	{
	  DESTROY(_audioThread);
	}

      _audioThread = [[NSThread alloc] initWithTarget: self
					     selector: @selector(audioThreadEntry)
					       object: nil];
      [_audioThread start];
    }

  NSDebugLog(@"[GSAudioPlayer] Audio playback started successfully | Timestamp: %ld", av_gettime());
  [_stateLock unlock];
}

- (void) stop
{
  [_stateLock lock];
  if (!_flags.playing && _audioThread == nil)
    {
      NSDebugLog(@"[GSAudioPlayer] Already stopped, ignoring stop request | Timestamp: %ld", av_gettime());
      [_stateLock unlock];
      return;
    }

  // Save current position for potential resume
  if (!_flags.reachedEOF)
    {
      _lastPosition = _audioClock;
      _flags.needsRestart = YES; // Mark for resume, not EOF restart
    }

  _flags.playing = NO;

  // Cancel and wait for video thread
  if (_audioThread)
    {
      [_audioThread cancel];

      // The codec and device remain owned by this worker until it exits.
      while (![_audioThread isFinished])
        {
          usleep(1000);
        }

      DESTROY(_audioThread);
    }

  NSDebugLog(@"[GSAudioPlayer] Audio playback stopped successfully | Timestamp: %ld", av_gettime());
  [_stateLock unlock];
}

- (void) setVolume: (float)volume
{
  if (volume < 0.0)
    {
      volume = 0.0;
    }

  if (volume > 1.0)
    {
      volume = 1.0;
    }

  // Muted...
  if (volume <= 0.0)
    {
      _flags.muted = YES;
    }
  else if (volume > 0.0)
    {
      _flags.muted = NO;
    }

  _volume = volume;
}

- (float) volume
{
  return _volume;
}

- (void) setMuted: (BOOL)muted
{
  _flags.muted = muted;
}

- (BOOL) isMuted
{
  return _flags.muted;
}

// Seeking methods
- (BOOL) seekToTime: (int64_t)timestamp
{
  [self flushSubtitles];
  // Clear existing audio packets
  [self _clearAudioPackets];

  // Reset codec state
  if (_audioCodecCtx)
    {
      avcodec_flush_buffers(_audioCodecCtx);
    }

  // Reset the audio clock and synchronization state
  // The clock will be properly initialized when the next packet is processed
  _resumeTime = timestamp;
  _audioClock = timestamp;
  _audioStartPTS = timestamp;
  _lastPosition = timestamp;
  _flags.started = NO; // Will be reset when first packet after seek is processed

  NSDebugLog(@"[GSAudioPlayer] Audio seek to timestamp %ld", timestamp);
  return YES;
}

// Audio clock access for synchronization
- (int64_t) currentAudioClock
{
  return _audioClock;
}

- (BOOL) isAudioStarted
{
  return _flags.started;
}

- (int64_t) currentPlaybackTime
{
  if (_flags.started)
    {
      // Return the current audio clock time
      return _audioClock;
    }
  return 0;
}

// Time stretching support
- (float) playbackRate
{
  return _playbackRate;
}

- (void) setPlaybackRate: (float)rate
{
  if (rate < 0.5f) rate = 0.5f;
  if (rate > 2.0f) rate = 2.0f;

  if (_playbackRate != rate)
    {
      _playbackRate = rate;

      // Reinitialize time stretching if it's already set up
      if (_stretchSwrCtx)
	{
	  [self cleanupTimeStretching];
	  [self initializeTimeStretching];
	}

      NSDebugLog(@"[GSAudioPlayer] Set playback rate to %.2f", rate);
    }
}

- (BOOL) initializeTimeStretching
{
  if (!_audioCodecCtx)
    {
      NSDebugLog(@"[GSAudioPlayer] Cannot initialize time stretching - no audio codec context");
      return NO;
    }

  // Clean up existing context
  [self cleanupTimeStretching];

  if (_playbackRate == 1.0f)
    {
      // No stretching needed
      return YES;
    }

  // Calculate stretched sample rate
  int stretchedSampleRate = (int)(_audioCodecCtx->sample_rate / _playbackRate);

  // Create resampler for time stretching
#if GS_HAVE_FFMPEG_CH_LAYOUT
  swr_alloc_set_opts2(&_stretchSwrCtx,
          &_audioCodecCtx->ch_layout,
          AV_SAMPLE_FMT_S16,
          stretchedSampleRate,  // Output at different rate for time stretch
          &_audioCodecCtx->ch_layout,
          _audioCodecCtx->sample_fmt,
          _audioCodecCtx->sample_rate,
          0, NULL);
#else
  _stretchSwrCtx = swr_alloc_set_opts(_stretchSwrCtx,
            GSInputChannelLayout(_audioCodecCtx),
            AV_SAMPLE_FMT_S16,
            stretchedSampleRate,
            GSInputChannelLayout(_audioCodecCtx),
            _audioCodecCtx->sample_fmt,
            _audioCodecCtx->sample_rate,
            0,
            NULL);
#endif

  int ret = swr_init(_stretchSwrCtx);
  if (ret < 0)
    {
      NSDebugLog(@"[GSAudioPlayer] Failed to initialize time stretching resampler");
      [self cleanupTimeStretching];
      return NO;
    }

  NSDebugLog(@"[GSAudioPlayer] Time stretching initialized with rate %.2f (sample rate: %d -> %d)",
	     _playbackRate, _audioCodecCtx->sample_rate, stretchedSampleRate);
  return YES;
}

- (void) cleanupTimeStretching
{
  if (_stretchedFrame)
    {
      av_frame_free(&_stretchedFrame);
      _stretchedFrame = NULL;
    }

  if (_stretchSwrCtx)
    {
      swr_free(&_stretchSwrCtx);
      _stretchSwrCtx = NULL;
    }
}

// Handle end of file - marks for EOF restart
- (void) handleEndOfFile
{
  _flags.reachedEOF = YES;
  _lastPosition = _audioClock; // Save current position
  [self stop];
}

/* FFmpeg returns ASS events as ReadOrder,Layer,Style,Name,MarginL,MarginR,
 * MarginV,Effect,Text. Preserve commas in Text and discard override styling.
 */
static NSString *
GSSubtitleText(AVSubtitleRect *rect)
{
  NSString *text;
  if (rect->text != NULL)
    return [NSString stringWithUTF8String: rect->text];
  if (rect->ass == NULL)
    return nil;
  text = [NSString stringWithUTF8String: rect->ass];
  NSUInteger pos = 0, i;
  for (i = 0; i < 8; i++)
    {
      NSRange comma = [text rangeOfString: @"," options: 0
                                   range: NSMakeRange(pos, [text length] - pos)];
      if (comma.location == NSNotFound)
        return nil;
      pos = NSMaxRange(comma);
    }
  text = [text substringFromIndex: pos];
  NSMutableString *plain = [NSMutableString string];
  BOOL override = NO;
  for (i = 0; i < [text length]; i++)
    {
      unichar c = [text characterAtIndex: i];
      if (c == '{') override = YES;
      else if (c == '}') override = NO;
      else if (!override) [plain appendFormat: @"%C", c];
    }
  [plain replaceOccurrencesOfString: @"\\N" withString: @"\n"
                           options: 0 range: NSMakeRange(0, [plain length])];
  [plain replaceOccurrencesOfString: @"\\n" withString: @"\n"
                           options: 0 range: NSMakeRange(0, [plain length])];
  [plain replaceOccurrencesOfString: @"\\h" withString: @" "
                           options: 0 range: NSMakeRange(0, [plain length])];
  return plain;
}

- (void) prepareSubtitlesWithFormatContext: (AVFormatContext *)formatCtx
{
  [_subtitleLock lock];
  avcodec_free_context(&_subtitleCodecCtx);
  [_subtitleCues removeAllObjects];
  _subtitleFormatCtx = formatCtx;
  _subtitleStreamIndex = -1;
  [_subtitleLock unlock];
}

- (NSArray *) subtitleStreams
{
  NSMutableArray *tracks = [NSMutableArray array];
  [_subtitleLock lock];
  unsigned int i;
  for (i = 0; _subtitleFormatCtx && i < _subtitleFormatCtx->nb_streams; i++)
    {
      AVStream *stream = _subtitleFormatCtx->streams[i];
      const AVCodecDescriptor *desc = avcodec_descriptor_get(stream->codecpar->codec_id);
      if (stream->codecpar->codec_type == AVMEDIA_TYPE_SUBTITLE && desc
          && (desc->props & AV_CODEC_PROP_TEXT_SUB)
          && avcodec_find_decoder(stream->codecpar->codec_id))
        {
          AVDictionaryEntry *language = av_dict_get(stream->metadata, "language", NULL, 0);
          AVDictionaryEntry *title = av_dict_get(stream->metadata, "title", NULL, 0);
          [tracks addObject: [NSDictionary dictionaryWithObjectsAndKeys:
            [NSNumber numberWithInt: i], @"index",
            language ? [NSString stringWithUTF8String: language->value] : @"", @"language",
            title ? [NSString stringWithUTF8String: title->value] : @"", @"title", nil]];
        }
    }
  [_subtitleLock unlock];
  return tracks;
}

- (int) subtitleStreamIndex
{
  [_subtitleLock lock];
  int index = _subtitleStreamIndex;
  [_subtitleLock unlock];
  return index;
}

- (BOOL) setSubtitleStreamIndex: (int)index
{
  AVCodecContext *context = NULL;
  [_subtitleLock lock];
  if (index != -1)
    {
      if (!_subtitleFormatCtx || index < 0 || index >= _subtitleFormatCtx->nb_streams)
        goto failure;
      AVStream *stream = _subtitleFormatCtx->streams[index];
      const AVCodecDescriptor *desc = avcodec_descriptor_get(stream->codecpar->codec_id);
      const AVCodec *codec = avcodec_find_decoder(stream->codecpar->codec_id);
      if (stream->codecpar->codec_type != AVMEDIA_TYPE_SUBTITLE || !desc
          || !(desc->props & AV_CODEC_PROP_TEXT_SUB) || !codec)
        goto failure;
      context = avcodec_alloc_context3(codec);
      if (!context || avcodec_parameters_to_context(context, stream->codecpar) < 0)
        goto failure;
      context->pkt_timebase = stream->time_base;
      if (avcodec_open2(context, codec, NULL) < 0)
        goto failure;
    }
  avcodec_free_context(&_subtitleCodecCtx);
  _subtitleCodecCtx = context;
  _subtitleStreamIndex = index;
  [_subtitleCues removeAllObjects];
  [_subtitleLock unlock];
  return YES;
failure:
  avcodec_free_context(&context);
  [_subtitleLock unlock];
  return NO;
}

- (void) flushSubtitles
{
  [_subtitleLock lock];
  if (_subtitleCodecCtx) avcodec_flush_buffers(_subtitleCodecCtx);
  [_subtitleCues removeAllObjects];
  [_subtitleLock unlock];
}

- (void) submitSubtitlePacket: (AVPacket *)packet
{
  [_subtitleLock lock];
  if (_subtitleCodecCtx && packet && packet->stream_index == _subtitleStreamIndex)
    {
      AVSubtitle subtitle = {0};
      int gotSubtitle = 0;
      AVPacket copy = *packet;
      int result = avcodec_decode_subtitle2(_subtitleCodecCtx, &subtitle, &gotSubtitle, &copy);
      if (result >= 0 && gotSubtitle)
        {
          AVRational timeBase = _subtitleFormatCtx->streams[_subtitleStreamIndex]->time_base;
          int64_t pts = subtitle.pts;
          if (pts == AV_NOPTS_VALUE && packet->pts != AV_NOPTS_VALUE)
            pts = av_rescale_q(packet->pts, timeBase, AV_TIME_BASE_Q);
          int64_t start = pts + (int64_t)subtitle.start_display_time * 1000;
          int64_t end = pts + (int64_t)subtitle.end_display_time * 1000;
          if (end <= start && packet->duration > 0)
            end = pts + av_rescale_q(packet->duration, timeBase, AV_TIME_BASE_Q);
          NSMutableArray *lines = [NSMutableArray array];
          unsigned int i;
          for (i = 0; i < subtitle.num_rects; i++)
            {
              NSString *text = GSSubtitleText(subtitle.rects[i]);
              if ([text length]) [lines addObject: text];
            }
          if (pts != AV_NOPTS_VALUE && end > start && [lines count])
            [_subtitleCues addObject: [NSDictionary dictionaryWithObjectsAndKeys:
              [NSNumber numberWithLongLong: start], @"start",
              [NSNumber numberWithLongLong: end], @"end",
              [lines componentsJoinedByString: @"\n"], @"text", nil]];
        }
      avsubtitle_free(&subtitle);
    }
  [_subtitleLock unlock];
}

- (NSString *) subtitleTextAtTime: (int64_t)timestamp
{
  NSMutableArray *lines = [NSMutableArray array];
  [_subtitleLock lock];
  NSUInteger i = 0;
  while (i < [_subtitleCues count])
    {
      NSDictionary *cue = [_subtitleCues objectAtIndex: i];
      if ([[cue objectForKey: @"end"] longLongValue] <= timestamp)
        { [_subtitleCues removeObjectAtIndex: i]; continue; }
      if ([[cue objectForKey: @"start"] longLongValue] <= timestamp)
        [lines addObject: [cue objectForKey: @"text"]];
      i++;
    }
  NSString *text = [lines componentsJoinedByString: @"\n"];
  [_subtitleLock unlock];
  return text;
}

- (NSString *) currentSubtitleText
{
  return [self subtitleTextAtTime: [self currentPlaybackTime]];
}

@end
