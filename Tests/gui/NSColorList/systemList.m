#include "Testing.h"

#include <Foundation/NSArray.h>
#include <Foundation/NSAutoreleasePool.h>
#include <Foundation/NSException.h>
#include <Foundation/NSFileManager.h>
#include <Foundation/NSPathUtilities.h>
#include <Foundation/NSString.h>

#include <AppKit/NSApplication.h>
#include <AppKit/NSColor.h>
#include <AppKit/NSColorList.h>
#include <AppKit/NSGraphics.h>

#include <GNUstepGUI/GSTheme.h>

@interface ColorTheme : GSTheme
{
  NSColorList *list;
}
- (id) initWithColor: (NSColor *)color;
@end

@implementation ColorTheme
- (id) initWithColor: (NSColor *)color
{
  self = [super initWithBundle: nil];
  if (self != nil && color != nil)
    {
      list = [[NSColorList alloc] initWithName: @"System"];
      [list setColor: color forKey: @"controlTextColor"];
    }
  return self;
}
- (void) dealloc
{
  [list release];
  [super dealloc];
}
- (NSColorList *) colors
{
  return list;
}
- (NSString *) name
{
  return @"ColorTheme";
}
@end

static BOOL
isRGB(NSColor *color, CGFloat r, CGFloat g, CGFloat b)
{
  color = [color colorUsingColorSpaceName: NSCalibratedRGBColorSpace];
  return color != nil
    && fabs([color redComponent] - r) < 0.01
    && fabs([color greenComponent] - g) < 0.01
    && fabs([color blueComponent] - b) < 0.01;
}

static NSUInteger
countNamed(NSArray *lists, NSString *name, id identical)
{
  NSUInteger count = 0;
  NSUInteger i;

  for (i = 0; i < [lists count]; i++)
    {
      NSColorList *l = [lists objectAtIndex: i];

      if ([[l name] isEqualToString: name]
        && (identical == nil || identical == l))
        {
          count++;
        }
    }
  return count;
}

int
main(int argc, char **argv)
{
  NSAutoreleasePool *pool = [NSAutoreleasePool new];
  NSFileManager *fm = [NSFileManager defaultManager];
  NSString *dir = [[NSSearchPathForDirectoriesInDomains(NSLibraryDirectory,
    NSUserDomainMask, YES) objectAtIndex: 0]
    stringByAppendingPathComponent: @"Colors"];
  NSString *systemPath = [dir stringByAppendingPathComponent: @"System.clr"];
  NSString *otherPath
    = [dir stringByAppendingPathComponent: @"SystemListTest.clr"];
  BOOL madeDir = NO;

  START_SET("NSColorList system list")

  NSColorList *stored;
  NSColorList *found;
  NSArray *lists;
  ColorTheme *magenta;
  ColorTheme *cyan;
  ColorTheme *plain;

  if ([fm fileExistsAtPath: systemPath] || [fm fileExistsAtPath: otherPath])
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
  [@"2\n0 1 0 0 1 controlTextColor\n0 0 1 0 1 storedMarker\n"
    writeToFile: systemPath atomically: YES];
  [@"1\n0 0 0 1 1 otherMarker\n" writeToFile: otherPath atomically: YES];

  PASS(isRGB([NSColor controlTextColor], 1, 0, 0),
    "a stored System list overrides the default system colors");
  stored = [NSColorList colorListNamed: @"System"];
  PASS(isRGB([stored colorWithKey: @"storedMarker"], 0, 1, 0),
    "the System list is the stored one");
  PASS([stored colorWithKey: @"windowBackgroundColor"] != nil,
    "colors missing in the stored list are filled in");

  NS_DURING
  {
    [NSApplication sharedApplication];
  }
  NS_HANDLER
  {
    if ([[localException name]
      isEqualToString: NSInternalInconsistencyException])
      {
        [fm removeFileAtPath: systemPath handler: nil];
        [fm removeFileAtPath: otherPath handler: nil];
        if (madeDir)
          {
            [fm removeFileAtPath: dir handler: nil];
          }
        SKIP("It looks like GNUstep backend is not yet installed")
      }
  }
  NS_ENDHANDLER

  plain = AUTORELEASE([[ColorTheme alloc] initWithColor: nil]);
  [GSTheme setTheme: plain];
  PASS(isRGB([NSColor controlTextColor], 1, 0, 0),
    "a theme without colors keeps the stored colors");

  magenta = AUTORELEASE([[ColorTheme alloc]
    initWithColor: [NSColor magentaColor]]);
  [GSTheme setTheme: magenta];
  PASS(isRGB([NSColor controlTextColor], 1, 0, 1),
    "the color list of a theme wins over the stored list");
  found = [NSColorList colorListNamed: @"System"];
  PASS(found == [magenta colors], "the System list is the list of the theme");
  PASS([found colorWithKey: @"windowBackgroundColor"] != nil,
    "colors missing in the theme list are filled in");

  cyan = AUTORELEASE([[ColorTheme alloc] initWithColor: [NSColor cyanColor]]);
  [GSTheme setTheme: cyan];
  PASS(isRGB([NSColor controlTextColor], 0, 1, 1)
    && [NSColorList colorListNamed: @"System"] == [cyan colors],
    "changing the theme changes the System list");

  [GSTheme setTheme: plain];
  PASS(isRGB([NSColor controlTextColor], 1, 0, 0),
    "leaving a theme with colors brings the stored colors back");

  lists = [NSColorList availableColorLists];
  PASS(countNamed(lists, @"System", stored) == 1,
    "the stored System list is available once and is the same object");
  PASS(countNamed(lists, @"SystemListTest", nil) == 1
    && isRGB([[NSColorList colorListNamed: @"SystemListTest"]
      colorWithKey: @"otherMarker"], 0, 0, 1),
    "other stored lists are available");
  PASS(isRGB([NSColor controlTextColor], 1, 0, 0),
    "reading all lists does not change the system colors");

  [GSTheme setTheme: magenta];
  PASS(isRGB([NSColor controlTextColor], 1, 0, 1)
    && [NSColorList colorListNamed: @"System"] == [magenta colors],
    "a theme still wins after all lists are read");
  [GSTheme setTheme: nil];

  [fm removeFileAtPath: systemPath handler: nil];
  [fm removeFileAtPath: otherPath handler: nil];
  if (madeDir)
    {
      [fm removeFileAtPath: dir handler: nil];
    }

  END_SET("NSColorList system list")

  [pool release];
  return 0;
}
