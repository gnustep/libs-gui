#include "Testing.h"

#include <Foundation/NSAutoreleasePool.h>
#include <Foundation/NSNotification.h>
#include <Foundation/NSObject.h>
#include <Foundation/NSString.h>
#include <Foundation/NSUserDefaults.h>

#include <AppKit/NSColor.h>
#include <AppKit/NSColorList.h>
#include <AppKit/NSGraphics.h>

@interface Counter : NSObject
{
@public
  int count;
}
- (void) colorsChanged: (NSNotification *)n;
@end

@implementation Counter
- (void) colorsChanged: (NSNotification *)n
{
  count++;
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

int
main(int argc, char **argv)
{
  NSAutoreleasePool *pool = [NSAutoreleasePool new];
  NSUserDefaults *defs = [NSUserDefaults standardUserDefaults];
  Counter *counter = [[Counter new] autorelease];
  int before;

  START_SET("NSColorList user defaults")

  [defs setObject: @"1 0 0" forKey: @"controlTextColor"];
  PASS(isRGB([NSColor controlTextColor], 1, 0, 0),
    "a system color set in the user defaults is used");
  PASS(isRGB([[NSColorList colorListNamed: @"System"]
    colorWithKey: @"controlTextColor"], 1, 0, 0),
    "the System list holds the color from the user defaults");

  [[NSNotificationCenter defaultCenter]
    addObserver: counter
       selector: @selector(colorsChanged:)
           name: NSSystemColorsDidChangeNotification
         object: nil];
  before = counter->count;
  [defs setObject: @"0 0 1" forKey: @"controlTextColor"];
  [[NSNotificationCenter defaultCenter]
    postNotificationName: NSUserDefaultsDidChangeNotification
                  object: defs];
  PASS(isRGB([NSColor controlTextColor], 0, 0, 1),
    "a change of the user defaults changes the system color");
  PASS(counter->count > before, "the change is announced");

  [[NSNotificationCenter defaultCenter] removeObserver: counter];
  [defs removeObjectForKey: @"controlTextColor"];
  [defs synchronize];

  END_SET("NSColorList user defaults")

  [pool release];
  return 0;
}
