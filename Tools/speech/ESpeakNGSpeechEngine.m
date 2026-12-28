#import "GSSpeechEngine.h"
#include "ESpeakNG.h"
#include <string.h>

/* Public speak_lib.h playback ABI, also available without the dev package. */
enum {
  AUDIO_OUTPUT_PLAYBACK = 0,
  espeakINITIALIZE_DONT_EXIT = 0x8000,
  POS_CHARACTER = 1,
  espeakCHARS_UTF8 = 1,
  espeakENDPAUSE = 0x1000
};

@interface ESpeakNGSpeechEngine : GSSpeechEngine
{
  void *library;
  int (*synth)(const void *, size_t, unsigned int, int, unsigned int,
               unsigned int, unsigned int *, void *);
  int (*synchronize)(void);
  int (*cancel)(void);
  int (*terminate)(void);
  NSCondition *condition;
  BOOL speaking;
  BOOL cancelled;
}
@end

@implementation ESpeakNGSpeechEngine
- (id)init
{
  int (*initialize)(int, int, const char *, int);

  if ((self = [super init]) == nil)
    {
      return nil;
    }
  library = openESpeakNG();
  if (library != NULL)
    {
      initialize = dlsym(library, "espeak_Initialize");
      synth = dlsym(library, "espeak_Synth");
      synchronize = dlsym(library, "espeak_Synchronize");
      cancel = dlsym(library, "espeak_Cancel");
      terminate = dlsym(library, "espeak_Terminate");
      if (initialize && synth && synchronize && cancel && terminate
          && initialize(AUDIO_OUTPUT_PLAYBACK, 0, NULL,
                        espeakINITIALIZE_DONT_EXIT) > 0)
        {
          condition = [NSCondition new];
          return self;
        }
    }
  [self release];
  return nil;
}

- (void)dealloc
{
  if (condition != nil)
    {
      terminate();
      [condition release];
    }
  if (library != NULL)
    {
      dlclose(library);
    }
  [super dealloc];
}

- (void)waitForPlayback: (id)client
{
  NSAutoreleasePool *pool = [NSAutoreleasePool new];
  BOOL finished = (synchronize() == 0);

  [condition lock];
  finished = finished && !cancelled;
  speaking = NO;
  [condition broadcast];
  [condition unlock];

  NS_DURING
    [client didFinishSpeaking: finished];
  NS_HANDLER
  NS_ENDHANDLER
  [pool drain];
}

- (void)startSpeaking: (NSString*)string notifyWhenDone: (id)client
{
  const char *text = [string UTF8String];

  [[[client delegate] connectionForProxy] enableMultipleThreads];
  [condition lock];
  if (text == NULL || synth(text, strlen(text) + 1, 0, POS_CHARACTER, 0,
                            espeakCHARS_UTF8 | espeakENDPAUSE, NULL, NULL) != 0)
    {
      [condition unlock];
      [client didFinishSpeaking: NO];
      return;
    }
  cancelled = NO;
  speaking = YES;
  [condition unlock];
  [NSThread detachNewThreadSelector: @selector(waitForPlayback:)
                           toTarget: self
                         withObject: client];
}

- (BOOL)isSpeaking
{
  BOOL result;

  [condition lock];
  result = speaking;
  [condition unlock];
  return result;
}

- (void)stopSpeaking
{
  [condition lock];
  if (speaking)
    {
      cancelled = YES;
      cancel();
      /* Let the old waiter finish before the next utterance starts. */
      while (speaking)
        {
          [condition wait];
        }
    }
  [condition unlock];
}
@end
