#import <AppKit/AppKit.h>
#include <unistd.h>
#include <getopt.h>

@interface SpeechDelegate : NSObject
{
  BOOL finished;
  BOOL succeeded;
}
- (int)waitForCompletion;
@end

@implementation SpeechDelegate
- (void)speechSynthesizer: (NSSpeechSynthesizer*)sender 
        didFinishSpeaking: (BOOL)success
{
  succeeded = success;
  finished = YES;
}

- (int)waitForCompletion
{
  NSRunLoop *loop = [NSRunLoop currentRunLoop];

  // Allow the distributed objects callback to return before exiting.
  while (!finished)
    {
      [loop runMode: NSDefaultRunLoopMode beforeDate: [NSDate distantFuture]];
    }
  return succeeded ? 0 : 1;
}
@end

int main(int argc, char **argv)
{
  NSAutoreleasePool * p = [NSAutoreleasePool new];
  NSMutableString *words = nil;
  NSString *outFile = nil;
  NSString *voice = nil;
  NSString *inFile = nil;
  NSSpeechSynthesizer *say;
  SpeechDelegate *delegate;
  BOOL started;
  int result;
  int ch;
  int i;

  while ((ch = getopt(argc, argv, "o:v:f:")) != -1)
    {
      switch (ch)
        {
        case 'o':
          outFile = [NSString stringWithUTF8String: optarg];
          break;
        case 'f':
          inFile = [NSString stringWithUTF8String: optarg];
          break;
        case 'v':
          voice = [NSString stringWithUTF8String: optarg];
          break;
        }
    }
  
  if (nil != inFile)
    {
      NSData *file = [NSData dataWithContentsOfFile: inFile];
      words = [[NSString stringWithCString: [file bytes]] mutableCopy];
    }
  else
    {
      words = [NSMutableString string];
      for (i = optind ; i < argc ; i++)
        {
          [words appendString: [NSString stringWithUTF8String: argv[i]]];
          [words appendString: @" "];
        }
    }

  // Don't interrupt other apps.
  while ([NSSpeechSynthesizer isAnyApplicationSpeaking])
    {
      [NSThread sleepForTimeInterval: 0.1];
    }

  say = [[NSSpeechSynthesizer alloc] initWithVoice: voice];
  delegate = [SpeechDelegate new];
  [say setDelegate: delegate];
  if (nil != outFile)
    {
      started = [say startSpeakingString: words toURL: [NSURL fileURLWithPath: outFile]];
    }
  else
    {
      started = [say startSpeakingString: words];
    }
  result = started ? [delegate waitForCompletion] : 1;
  [say setDelegate: nil];
  [delegate release];
  RELEASE(p);
  return result;
}
