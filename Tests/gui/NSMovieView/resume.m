#import "Testing.h"
#ifdef TEST_AVCODEC
#import "GSMovieView.h"
#import "GSAudioPlayer.h"
#import "GSAVUtils.h"
#include <libavutil/opt.h>

@interface ResumeMovieView : GSMovieView
{
  int _presented;
}

- (void) prepareTest;
- (int) presented;

@end

@implementation ResumeMovieView

- (void) prepareTest
{
  _formatCtx = avformat_alloc_context();
  AVStream *stream = avformat_new_stream(_formatCtx, NULL);
  stream->time_base = (AVRational){1, 10};
  stream->codecpar->codec_type = AVMEDIA_TYPE_VIDEO;
  stream->codecpar->codec_id = AV_CODEC_ID_RAWVIDEO;
  stream->codecpar->format = AV_PIX_FMT_RGB24;
  stream->codecpar->width = 16;
  stream->codecpar->height = 16;
  [self prepareWithFormatContext: _formatCtx streamIndex: 0];
  _resumeTime = 1500000;
  _lastPts = 15;
}

- (void) renderFrame: (AVFrame *)frame
{
  _presented++;
}

- (int) presented
{
  return _presented;
}

@end

@interface ResumeAudioPlayer : GSAudioPlayer

- (BOOL) prepareTest;

@end

@implementation ResumeAudioPlayer

- (BOOL) prepareTest
{
  const AVCodec *codec = avcodec_find_decoder(AV_CODEC_ID_PCM_S16LE);
  _audioCodecCtx = avcodec_alloc_context3(codec);
  _audioCodecCtx->sample_rate = 48000;
#if LIBAVUTIL_VERSION_MAJOR >= 57
  av_channel_layout_default(&_audioCodecCtx->ch_layout, 2);
#else
  _audioCodecCtx->channels = 2;
  _audioCodecCtx->channel_layout = AV_CH_LAYOUT_STEREO;
#endif
  if (avcodec_open2(_audioCodecCtx, codec, NULL) < 0)
    return NO;
  _audioFrame = av_frame_alloc();
  _timeBase = (AVRational){1, 48000};
  _swrCtx = swr_alloc();
#if LIBAVUTIL_VERSION_MAJOR >= 57
  av_opt_set_chlayout(_swrCtx, "in_chlayout", &_audioCodecCtx->ch_layout, 0);
  av_opt_set_chlayout(_swrCtx, "out_chlayout", &_audioCodecCtx->ch_layout, 0);
#else
  av_opt_set(_swrCtx, "in_channel_layout", "stereo", 0);
  av_opt_set(_swrCtx, "out_channel_layout", "stereo", 0);
#endif
  av_opt_set_int(_swrCtx, "in_sample_rate", 48000, 0);
  av_opt_set_int(_swrCtx, "out_sample_rate", 48000, 0);
  av_opt_set_sample_fmt(_swrCtx, "in_sample_fmt", AV_SAMPLE_FMT_S16, 0);
  av_opt_set_sample_fmt(_swrCtx, "out_sample_fmt", AV_SAMPLE_FMT_S16, 0);
  if (swr_init(_swrCtx) < 0)
    return NO;
  ao_initialize();
  _aoFmt.bits = 16;
  _aoFmt.channels = 2;
  _aoFmt.rate = 48000;
  _aoFmt.byte_format = AO_FMT_NATIVE;
  _aoDev = ao_open_live(ao_driver_id("null"), &_aoFmt, NULL);
  return _aoDev != NULL;
}

@end

static int
stretchedSamples(float rate, BOOL trim)
{
  ResumeAudioPlayer *audio = [[ResumeAudioPlayer alloc] init];
  BOOL ready = [audio prepareTest];
  AVPacket *packet;
  int samples = -1;

  [audio setPlaybackRate: rate];
  ready = ready && [audio initializeTimeStretching];
  PASS(ready, "prepare a real stretching resampler and silent output");
  if (ready)
    {
      if (trim)
        [audio seekToTime: 1500000];
      packet = av_packet_alloc();
      av_new_packet(packet, 4800 * 2 * sizeof(int16_t));
      memset(packet->data, 0, packet->size);
      packet->pts = packet->dts = 69600;
      samples = [audio decodePacket: packet];
      av_packet_free(&packet);
    }
  RELEASE(audio);
  return samples;
}

#endif

int
main(void)
{
  START_SET("Movie resume preroll")
#ifdef TEST_AVCODEC
  ResumeMovieView *view = [[ResumeMovieView alloc]
    initWithFrame: NSMakeRect(0, 0, 16, 16)];
  ResumeAudioPlayer *audio = [[ResumeAudioPlayer alloc] init];
  AVPacket *packet = av_packet_alloc();
  int i;

  [view prepareTest];
  av_new_packet(packet, 16 * 16 * 3);
  memset(packet->data, 0, packet->size);
  for (i = 0; i < 15; i++)
    {
      packet->pts = packet->dts = i;
      [view decodePacket: packet];
    }
  PASS([view presented] == 0, "video preroll is decoded but not presented");
  PASS([view getCurrentTimestamp] == 1500000,
    "preroll does not move the paused position backwards");
  packet->pts = packet->dts = 15;
  [view decodePacket: packet];
  PASS([view presented] == 1, "video resumes at the saved position");
  packet->pts = AV_NOPTS_VALUE;
  packet->dts = 16;
  AVPacket queued = AVPacketFromNSDictionary(NSDictionaryFromAVPacket(packet));
  [view decodePacket: &queued];
  PASS([view getCurrentTimestamp] == 1600000,
    "queued decode timestamps preserve position when presentation is absent");
  av_packet_unref(packet);

  PASS([audio prepareTest], "prepare PCM decoder and silent output device");
  [audio seekToTime: 1500000];
  av_new_packet(packet, 4800 * 2 * sizeof(int16_t));
  memset(packet->data, 0, packet->size);
  packet->pts = packet->dts = 48000;
  PASS([audio decodePacket: packet] == 0,
    "audio frames before the resume position are silent");
  packet->pts = AV_NOPTS_VALUE;
  PASS([audio decodePacket: packet] == 0,
    "audio preroll with only a decode timestamp stays silent");
  packet->pts = packet->dts = 69600;
  PASS([audio decodePacket: packet] == 2400,
    "only the latter half of an audio frame crossing resume is played");
  [audio setPlaybackRate: 2.0];
  PASS([audio decodePacket: packet] == 2400,
    "an unstretched frame trims all preroll after changing to double speed");
  [audio setPlaybackRate: 0.5];
  PASS([audio decodePacket: packet] == 2400,
    "an unstretched frame trims preroll correctly at half speed too");
  [audio setPlaybackRate: 1.0];
  packet->pts = packet->dts = 74400;
  PASS([audio decodePacket: packet] == 4800,
    "audio after the resume position is played in full");
  av_packet_free(&packet);
  RELEASE(audio);
  {
    int fast = stretchedSamples(2.0, NO);
    int fastTrimmed = stretchedSamples(2.0, YES);
    int slow = stretchedSamples(0.5, NO);
    int slowTrimmed = stretchedSamples(0.5, YES);
    PASS(fast > 1200 && fastTrimmed == fast - 1200,
      "an actually stretched frame trims using its halved sample rate");
    PASS(slow > 4800 && slowTrimmed == slow - 4800,
      "an actually stretched frame trims using its doubled sample rate");
  }
  RELEASE(view);
#else
  SKIP("FFmpeg support is not configured")
#endif
  END_SET("Movie resume preroll")
  return 0;
}
