#include "Testing.h"

#include <Foundation/NSArray.h>
#include <Foundation/NSAutoreleasePool.h>
#include <Foundation/NSFileManager.h>
#include <Foundation/NSPathUtilities.h>
#include <Foundation/NSString.h>

#include <AppKit/NSColor.h>
#include <AppKit/NSColorList.h>

int
main(int argc, char **argv)
{
  NSAutoreleasePool *pool = [NSAutoreleasePool new];
  NSFileManager *fm = [NSFileManager defaultManager];
  NSString *dir = [[NSSearchPathForDirectoriesInDomains(NSLibraryDirectory,
    NSUserDomainMask, YES) objectAtIndex: 0]
    stringByAppendingPathComponent: @"Colors"];
  NSString *systemPath = [dir stringByAppendingPathComponent: @"System.clr"];
  BOOL madeDir = NO;

  START_SET("NSColorList initialization order")

  NSColorList *stored;
  NSColorList *found;

  if ([fm fileExistsAtPath: systemPath])
    {
      SKIP("a System color list is already stored for this user")
    }
  if ([fm fileExistsAtPath: dir] == NO)
    {
      madeDir = [fm createDirectoryAtPath: dir
              withIntermediateDirectories: YES
                               attributes: nil
                                    error: NULL];
    }

  PASS([[NSColor redColor] redComponent] == 1.0,
    "a color can be used before any color list");
  [@"1\n0 0 1 0 1 storedMarker\n" writeToFile: systemPath atomically: YES];
  stored = [NSColorList colorListNamed: @"System"];
  PASS([stored colorWithKey: @"storedMarker"] != nil,
    "using a color does not read the System list");

  [stored removeFile];
  found = [NSColorList colorListNamed: @"System"];
  PASS([fm fileExistsAtPath: systemPath] == NO
    && found != nil && found != stored,
    "removing the stored System list brings the default one back");
  PASS([found colorWithKey: @"storedMarker"] == nil
    && [found colorWithKey: @"windowBackgroundColor"] != nil,
    "the default System list holds only the system colors");

  [fm removeFileAtPath: systemPath handler: nil];
  if (madeDir)
    {
      [fm removeFileAtPath: dir handler: nil];
    }

  END_SET("NSColorList initialization order")

  [pool release];
  return 0;
}
