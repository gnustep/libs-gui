#include "Testing.h"

#include <Foundation/NSArray.h>
#include <Foundation/NSAutoreleasePool.h>
#include <Foundation/NSFileManager.h>
#include <Foundation/NSPathUtilities.h>
#include <Foundation/NSString.h>

#include <AppKit/NSColorList.h>

int
main(int argc, char **argv)
{
  NSAutoreleasePool *pool = [NSAutoreleasePool new];
  NSFileManager *fm = [NSFileManager defaultManager];
  NSString *dir = [[NSSearchPathForDirectoriesInDomains(NSLibraryDirectory,
    NSUserDomainMask, YES) objectAtIndex: 0]
    stringByAppendingPathComponent: @"Colors"];
  NSString *otherPath
    = [dir stringByAppendingPathComponent: @"FirstLookupTest.clr"];
  BOOL madeDir = NO;

  START_SET("NSColorList first lookup")

  NSColorList *found;

  if ([fm fileExistsAtPath: otherPath])
    {
      SKIP("the test color list is already stored for this user")
    }
  if ([fm fileExistsAtPath: dir] == NO)
    {
      madeDir = [fm createDirectoryAtPath: dir
              withIntermediateDirectories: YES
                               attributes: nil
                                    error: NULL];
    }
  [@"1\n0 0 0 1 1 otherMarker\n" writeToFile: otherPath atomically: YES];

  found = [NSColorList colorListNamed: @"System"];
  PASS(found != nil,
    "the System list is found before any color has been used");
  PASS([found colorWithKey: @"windowBackgroundColor"] != nil,
    "it holds the system colors");
  [NSColorList availableColorLists];
  PASS(found != nil && [NSColorList colorListNamed: @"System"] == found,
    "it stays the same list after all lists are read");

  [fm removeFileAtPath: otherPath handler: nil];
  if (madeDir)
    {
      [fm removeFileAtPath: dir handler: nil];
    }

  END_SET("NSColorList first lookup")

  [pool release];
  return 0;
}
