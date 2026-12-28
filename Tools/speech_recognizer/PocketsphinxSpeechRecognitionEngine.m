/* Implementation of class PocketsphinxSpeechRecognitionEngine
   Copyright (C) 2019 Free Software Foundation, Inc.
   
   By: Gregory John Casamento
   Date: Fri Dec  6 04:55:59 EST 2019

   This file is part of the GNUstep Library.
   
   This library is free software; you can redistribute it and/or
   modify it under the terms of the GNU Lesser General Public
   License as published by the Free Software Foundation; either
   version 2 of the License, or (at your option) any later version.
   
   This library is distributed in the hope that it will be useful,
   but WITHOUT ANY WARRANTY; without even the implied warranty of
   MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
   Lesser General Public License for more details.
   
   You should have received a copy of the GNU Lesser General Public
   License along with this library; if not, write to the Free
   Software Foundation, Inc., 51 Franklin Street, Fifth Floor,
   Boston, MA 02110 USA.
*/

#import "GSSpeechRecognitionEngine.h"
#import <Foundation/NSDistributedNotificationCenter.h>

#ifdef HAVE_POCKETSPHINX_ENDPOINTER
#include <pocketsphinx.h>
#include <portaudio.h>
#else
#include <sphinxbase/err.h>
#include <sphinxbase/ad.h>
#include <pocketsphinx/pocketsphinx.h>

static const arg_t cont_args_def[] = {
    POCKETSPHINX_OPTIONS,
    /* Argument file. */
    {"-argfile",
     ARG_STRING,
     NULL,
     "Argument file giving extra arguments."},
    {"-adcdev",
     ARG_STRING,
     NULL,
     "Name of audio device to use for input."},
    {"-infile",
     ARG_STRING,
     NULL,
     "Audio file to transcribe."},
    {"-inmic",
     ARG_BOOLEAN,
     "yes",
     "Transcribe audio from microphone."},
    {"-time",
     ARG_BOOLEAN,
     "no",
     "Print word times in file transcription."},
    CMDLN_EMPTY_OPTION
};

#endif

@interface PocketsphinxSpeechRecognitionEngine : GSSpeechRecognitionEngine
{
  ps_decoder_t *ps;
  NSThread *_listeningThread;
}
@end

@implementation PocketsphinxSpeechRecognitionEngine

- (id)init
{
  if ((self = [super init]) != nil)
    {
#ifdef HAVE_POCKETSPHINX_ENDPOINTER
      ps_config_t *config = ps_config_init(NULL);

      if (config != NULL)
        {
          ps_config_set_str(config, "loglevel", "ERROR");
          ps_default_search_args(config);
          ps = ps_init(config);
          ps_config_free(config);
        }
#else
      char *arg[] = { "", "-inmic", "yes" };
      cmd_ln_t *config = cmd_ln_parse_r(NULL, cont_args_def, 3, arg, TRUE);

      if (config != NULL)
        {
          err_set_logfp(NULL);
          err_set_debug_level(0);
          ps_default_search_args(config);
          ps = ps_init(config);
          cmd_ln_free_r(config);
        }
#endif
      if (ps == NULL)
        {
          NSLog(@"Could not initialize PocketSphinx");
          RELEASE(self);
          return nil;
        }
    }
  return self;
}

- (void) dealloc
{
  RELEASE(_listeningThread);
  if (ps != NULL)
    {
      ps_free(ps);
    }
  [super dealloc];
}

- (void) _recognizedWord: (NSString *)word
{
  [[NSDistributedNotificationCenter defaultCenter]
    postNotificationName: GSSpeechRecognizerDidRecognizeWordNotification
                  object: word
                userInfo: nil];
}

- (void) finishUtterance
{
  const char *hyp;

  if (ps_end_utt(ps) < 0)
    {
      return;
    }
  hyp = ps_get_hyp(ps, NULL);
  if (hyp != NULL)
    {
      NSString *word = [[NSString alloc] initWithUTF8String: hyp];

      [self performSelectorOnMainThread: @selector(_recognizedWord:)
                             withObject: word
                          waitUntilDone: NO];
      RELEASE(word);
    }
}

#ifdef HAVE_POCKETSPHINX_ENDPOINTER
- (void) recognize
{
  int rate = ps_config_int(ps_get_config(ps), "samprate");
  ps_endpointer_t *ep = ps_endpointer_init(0, 0, PS_VAD_LOOSE, rate, 0);
  PaStream *stream = NULL;
  PaError error;
  size_t size;
  int16 *frame;
  BOOL started = NO;

  if (ep == NULL)
    {
      NSLog(@"Could not initialize PocketSphinx speech detection");
      return;
    }
  size = ps_endpointer_frame_size(ep);
  frame = malloc(size * sizeof(*frame));
  if (frame == NULL)
    {
      ps_endpointer_free(ep);
      return;
    }

  error = Pa_Initialize();
  if (error != paNoError)
    {
      goto done;
    }
  error = Pa_OpenDefaultStream(&stream, 1, 0, paInt16, rate, size, NULL, NULL);
  if (error != paNoError)
    {
      goto terminate;
    }
  error = Pa_StartStream(stream);
  while (error == paNoError && ![[NSThread currentThread] isCancelled])
    {
      const int16 *speech;

      // The endpointer requires exactly one complete frame per call.
      error = Pa_ReadStream(stream, frame, size);
      if (error == paInputOverflowed)
        {
          // PortAudio dropped older samples but filled the current frame.
          error = paNoError;
        }
      if (error != paNoError)
        {
          break;
        }
      speech = ps_endpointer_process(ep, frame);
      if (speech == NULL)
        {
          continue;
        }
      if (!started)
        {
          if (ps_start_utt(ps) < 0)
            {
              NSLog(@"Failed to start utterance");
              break;
            }
          started = YES;
        }
      if (ps_process_raw(ps, speech, size, 0, 0) < 0)
        {
          NSLog(@"Failed to decode speech");
          break;
        }
      if (!ps_endpointer_in_speech(ep))
        {
          [self finishUtterance];
          started = NO;
        }
    }
  if (started)
    {
      ps_end_utt(ps);
    }
  Pa_CloseStream(stream);
terminate:
  Pa_Terminate();
done:
  if (error != paNoError)
    {
      NSLog(@"Speech recognition audio error: %s", Pa_GetErrorText(error));
    }
  free(frame);
  ps_endpointer_free(ep);
}
#else
/*
 * NOTE: This code is derived from continuous.c under pocketsphinx 
 *       which is MIT licensed
 * Main utterance processing loop:
 *     while (YES) {
 *        start utterance and wait for speech to process
 *        decoding till end-of-utterance silence will be detected
 *        print utterance result;
 *     }
 */
- (void) recognize
{
  ad_rec_t *ad;
  int16 adbuf[2048];
  BOOL utt_started, in_speech;
  int32 k;
  cmd_ln_t *config = ps_get_config(ps);

  NSDebugLog(@"** Starting speech recognition loop");
  if ((ad = ad_open_dev(cmd_ln_str_r(config, "-adcdev"),
                        (int) cmd_ln_float32_r(config,
                                               "-samprate"))) == NULL)
    {
      NSLog(@"Failed to open audio device");
      return;
    }
  
  if (ad_start_rec(ad) < 0)
    {
      NSLog(@"Failed to start recording");
      ad_close(ad);
      return;
    }
  
  if (ps_start_utt(ps) < 0)
    {
      NSLog(@"Failed to start utterance");
      ad_close(ad);
      return;
    }
  
  utt_started = NO;
  NSDebugLog(@"Ready.... <%@, %d>", _listeningThread, [_listeningThread isCancelled]);
  
  while (![[NSThread currentThread] isCancelled])
    {
      if ((k = ad_read(ad, adbuf, 2048)) < 0)
        {
          NSLog(@"Failed to read audio");
          break;
        }
      
      ps_process_raw(ps, adbuf, k, FALSE, FALSE);
      in_speech = ps_get_in_speech(ps);

      if (in_speech && !utt_started)
        {
          utt_started = YES;
          NSDebugLog(@"Listening...");
        }
      
      if (!in_speech && utt_started)
        {
          /* speech -> silence transition, time to start new utterance  */
          [self finishUtterance];
          if (ps_start_utt(ps) < 0)
            {
              NSLog(@"Failed to start utterance");
            }
          
          utt_started = NO;
          NSDebugLog(@"Ready.... <%@, %d>", _listeningThread, [_listeningThread isCancelled]);
        }
      [NSThread sleepForTimeInterval: 0.01];
    }

  // Close everything...
  ps_end_utt(ps);
  ad_close(ad);
}

#endif

- (void) listen
{
  NSAutoreleasePool *pool = [NSAutoreleasePool new];

  [self recognize];
  [pool drain];
}

- (void) start
{
  _listeningThread =
    [[NSThread alloc] initWithTarget: self
                            selector: @selector(listen)
                              object: nil];
  [_listeningThread setName: @"Speech Recognition Loop"];
  NSLog(@"Starting - Thread info for speech recognition server %@", _listeningThread);
  [_listeningThread start];
}

- (void) stop
{
  NSLog(@"Stop listening thread %@", _listeningThread);
  [_listeningThread cancel];
  RELEASE(_listeningThread);
  _listeningThread = nil;
}

@end

@implementation GSSpeechRecognitionEngine (Pocketsphinx)

+ (GSSpeechRecognitionEngine*)defaultSpeechRecognitionEngine
{
  return AUTORELEASE([[PocketsphinxSpeechRecognitionEngine alloc] init]);
}

@end
