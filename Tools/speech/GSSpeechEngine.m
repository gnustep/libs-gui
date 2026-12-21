#import "GSSpeechEngine.h"

@implementation GSSpeechEngine
+ (GSSpeechEngine*)defaultSpeechEngine
{
  GSSpeechEngine *engine = [NSClassFromString(@"ESpeakNGSpeechEngine") new];

  if (engine == nil)
    {
      engine = [NSClassFromString(@"FliteSpeechEngine") new];
    }
  return [engine autorelease];
}

- (void)startSpeaking: (NSString*)aString notifyWhenDone: (id)anObject{}
- (void)stopSpeaking {}
- (BOOL)isSpeaking { return NO; }
- (NSArray*)voices { return [NSArray arrayWithObject: @"default"]; }
- (void)setVoice: (NSString*)aVoice {}
- (NSString*)voice { return @"default"; }
- (NSString*)defaultVoice { return @"default"; }
@end
