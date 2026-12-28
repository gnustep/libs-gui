/* Exercise service discovery without installing or starting a speech engine. */
#import <Foundation/Foundation.h>
#import "Testing.h"

static NSArray *libraryPaths;

static NSArray *
TestLibraryPaths(NSSearchPathDirectory directory,
  NSSearchPathDomainMask domains, BOOL expand)
{
  return libraryPaths;
}

#define NSSearchPathForDirectoriesInDomains TestLibraryPaths
#import "GSSpeechServerLaunch.h"
#undef NSSearchPathForDirectoriesInDomains

int
main(int argc, char **argv)
{
  CREATE_AUTORELEASE_POOL(pool);
  NSFileManager *fm = [NSFileManager defaultManager];
  NSString *executable = [[[NSProcessInfo processInfo] arguments]
    objectAtIndex: 0];
  NSString *root;
  NSString *bundle;
  NSString *resources;
  NSString *marker;
  NSDate *deadline;

  if (![executable isAbsolutePath])
    {
      executable = [[fm currentDirectoryPath]
        stringByAppendingPathComponent: executable];
    }
  bundle = [executable stringByDeletingLastPathComponent];
  marker = [bundle stringByAppendingPathComponent: @"launched"];
  if ([[bundle pathExtension] isEqual: @"service"])
    {
      BOOL written = [@"launched" writeToFile: marker atomically: YES];

      RELEASE(pool);
      return written ? 0 : 1;
    }

  START_SET("Speech service launch")
  root = [NSTemporaryDirectory() stringByAppendingPathComponent:
    [[NSProcessInfo processInfo] globallyUniqueString]];
  libraryPaths = [NSArray arrayWithObjects:
    [root stringByAppendingPathComponent: @"User Library"],
    [root stringByAppendingPathComponent: @"System Library"], nil];
  PASS(!GSSpeechServerLaunch(@"MissingSpeechServer"),
    "missing service returns failure");

  bundle = [[libraryPaths objectAtIndex: 1] stringByAppendingPathComponent:
    @"Services/TestSpeechServer.service"];
  resources = [bundle stringByAppendingPathComponent: @"Resources"];
  PASS([fm createDirectoryAtPath: resources withIntermediateDirectories: YES
    attributes: nil error: NULL], "create isolated service fixture");
  PASS([@"{ NSExecutable = TestSpeechServer; NSServices = (); }"
    writeToFile: [resources stringByAppendingPathComponent:
      @"Info-gnustep.plist"] atomically: YES], "write service metadata");
  PASS([fm copyItemAtPath: executable toPath:
    [bundle stringByAppendingPathComponent: @"TestSpeechServer"] error: NULL],
    "copy test executable into service bundle");
  PASS(GSSpeechServerLaunch(@"TestSpeechServer"),
    "find service in a later library domain and launch a path with spaces");

  marker = [bundle stringByAppendingPathComponent: @"launched"];
  deadline = [NSDate dateWithTimeIntervalSinceNow: 5.0];
  while (![fm fileExistsAtPath: marker]
    && [deadline timeIntervalSinceNow] > 0)
    {
      [NSThread sleepForTimeInterval: 0.01];
    }
  PASS([fm fileExistsAtPath: marker], "service executable actually ran");
  PASS([fm removeItemAtPath: root error: NULL], "remove service fixture");
  END_SET("Speech service launch")
  RELEASE(pool);
  return 0;
}

