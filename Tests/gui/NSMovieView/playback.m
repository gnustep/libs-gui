#import "Testing.h"
#ifdef TEST_AVCODEC
#import "GSMovieView.h"
#import "GSAudioPlayer.h"
#include <libavutil/intreadwrite.h>

/* Silence and a null player keep these tests independent of sound hardware. */
static NSString *
silentMovie(void)
{
  NSMutableData *data = [NSMutableData dataWithLength: 44 + 3 * 48000 * 4];
  uint8_t *p = [data mutableBytes];
  NSString *path = [NSTemporaryDirectory() stringByAppendingPathComponent:
    [[[NSProcessInfo processInfo] globallyUniqueString] stringByAppendingString: @".wav"]];
  memcpy(p, "RIFF", 4); AV_WL32(p + 4, [data length] - 8);
  memcpy(p + 8, "WAVEfmt ", 8); AV_WL32(p + 16, 16);
  AV_WL16(p + 20, 1); AV_WL16(p + 22, 2); AV_WL32(p + 24, 48000);
  AV_WL32(p + 28, 48000 * 4); AV_WL16(p + 32, 4); AV_WL16(p + 34, 16);
  memcpy(p + 36, "data", 4); AV_WL32(p + 40, [data length] - 44);
  return [data writeToFile: path atomically: YES] ? path : nil;
}

@interface SilentAudio : GSAudioPlayer
{
@public
  BOOL startCalled;
}
@end
@implementation SilentAudio
- (void) start { startCalled = YES; }
- (void) stop { }
@end

@interface PlaybackView : GSMovieView
- (BOOL) prepareTest: (NSString *)path;
- (GSAudioPlayer *) player;
- (BOOL) hasVideoWorker;
- (BOOL) canReadAudio;
- (void) playAt: (int64_t)timestamp;
- (void) silentVideoAtElapsed: (int64_t)elapsed;
- (void) pauseClock;
@end

@implementation PlaybackView
- (BOOL) prepareTest: (NSString *)path
{
  if (avformat_open_input(&_formatCtx, [path fileSystemRepresentation], NULL, NULL) < 0
      || avformat_find_stream_info(_formatCtx, NULL) < 0)
    return NO;
  _stream = _formatCtx->streams[0];
  _timeBase = _stream->time_base;
  _videoStreamIndex = -1;
  _audioStreamIndex = 0;
  DESTROY(_audioPlayer);
  _audioPlayer = [SilentAudio new];
  AVStream *subtitle = avformat_new_stream(_formatCtx, NULL);
  subtitle->codecpar->codec_type = AVMEDIA_TYPE_SUBTITLE;
  subtitle->codecpar->codec_id = AV_CODEC_ID_SUBRIP;
  subtitle->time_base = (AVRational){1, 1000};
  [_audioPlayer prepareSubtitlesWithFormatContext: _formatCtx];
  return YES;
}
- (GSAudioPlayer *) player { return _audioPlayer; }
- (BOOL) hasVideoWorker { return _videoThread != nil; }
- (void) feed { }
- (void) videoThreadEntry { }
- (BOOL) canReadAudio
{
  AVPacket *packet = av_packet_alloc();
  BOOL read = av_read_frame(_formatCtx, packet) >= 0 && packet->stream_index == 0;
  av_packet_free(&packet);
  return read;
}
- (void) playAt: (int64_t)timestamp
{
  _lastPts = av_rescale_q(timestamp, AV_TIME_BASE_Q, _timeBase);
  _videoClockStartTime = 0;
  _flags.playing = YES;
}
- (void) silentVideoAtElapsed: (int64_t)elapsed
{
  _videoStreamIndex = 0;
  _audioStreamIndex = -1;
  _lastPts = 0;
  _videoClockStartPTS = 0;
  _videoClockStartTime = av_gettime() - elapsed;
  _flags.playing = YES;
}
- (void) pauseClock { _flags.playing = NO; }
@end

static void
cue(GSAudioPlayer *player, int64_t pts, int64_t duration, const char *text)
{
  AVPacket *packet = av_packet_alloc();
  av_new_packet(packet, strlen(text));
  memcpy(packet->data, text, strlen(text));
  packet->stream_index = 1;
  packet->pts = pts;
  packet->duration = duration;
  [player submitSubtitlePacket: packet];
  av_packet_free(&packet);
}
#endif

int
main(void)
{
  START_SET("Movie audio-only playback and subtitle clocks")
#ifdef TEST_AVCODEC
  NSString *path = silentMovie();
  PlaybackView *view = [[PlaybackView alloc] initWithFrame: NSMakeRect(0, 0, 16, 16)];
  BOOL prepared = path != nil && [view prepareTest: path];
  PASS(prepared, "prepare a real seekable silent audio file");
  if (prepared)
    {
      [view displayCurrentFrame];
      PASS([view canReadAudio], "displaying an audio-only frame does not drain the demuxer");
      [view gotoBeginning: nil];
      PASS([view canReadAudio], "audio-only gotoBeginning leaves packets for playback");
      [view gotoEnd: nil];
      PASS([view canReadAudio], "audio-only gotoEnd leaves packets for playback");
      [view seekToTime: 0];
      [view start: nil];
      PASS([view isPlaying] && ((SilentAudio *)[view player])->startCalled,
           "audio-only playback still starts its audio player");
      PASS(![view hasVideoWorker], "audio-only playback does not create a video worker");
      [view stop: nil];

      PASS([view setSubtitleStreamIndex: 1], "select the test caption track");
      cue([view player], 1000, 2000, "Paused caption");
      [view playAt: 1500000];
      PASS([[view currentSubtitleText] isEqual: @"Paused caption"], "caption is visible before pausing");
      [view stop: nil];
      PASS([[[view player] subtitleTextAtTime: 1500000] length] == 0,
           "the internal stop seek really flushed decoded cues");
      PASS([[view currentSubtitleText] isEqual: @"Paused caption"],
           "an ordinary pause preserves the displayed caption");
      [view stop: nil];
      PASS([[view currentSubtitleText] isEqual: @"Paused caption"], "repeated pause preserves the caption");
      PASS(![view setSubtitleStreamIndex: 99]
           && [[view currentSubtitleText] isEqual: @"Paused caption"],
           "a failed track selection preserves the paused caption");
      PASS([view seekToTime: 0] && [[view currentSubtitleText] length] == 0,
           "an explicit seek clears the paused caption");
      cue([view player], 1000, 2000, "Paused again");
      [view playAt: 1500000];
      [view stop: nil];
      [view setSubtitleStreamIndex: -1];
      [view setSubtitleStreamIndex: 1];
      PASS([[view currentSubtitleText] length] == 0, "changing tracks does not revive a cached caption");

      cue([view player], 200, 600, "Between frames");
      [view silentVideoAtElapsed: 500000];
      PASS([[view currentSubtitleText] isEqual: @"Between frames"],
           "silent video shows a cue between its decoded frames");
      [view pauseClock];
      PASS([view getCurrentTimestamp] == 0 && [[view currentSubtitleText] length] == 0,
           "a paused clock uses the frame timestamp instead of elapsed wall time");
      [view silentVideoAtElapsed: 500000];
      [view stop: nil];
      PASS([[view currentSubtitleText] isEqual: @"Between frames"]
           && [view getCurrentTimestamp] >= 500000,
           "pausing silent video freezes the running clock and caption");
      [view setMovie: nil];
      PASS([[view currentSubtitleText] length] == 0, "unloading clears the paused caption");
    }
  RELEASE(view);
  if (path != nil)
    [[NSFileManager defaultManager] removeFileAtPath: path handler: nil];
#else
  SKIP("FFmpeg support is not configured")
#endif
  END_SET("Movie audio-only playback and subtitle clocks")
  return 0;
}
