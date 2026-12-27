/* A menu's delegate that fills it in -menuNeedsUpdate: is asked once for
   an update, not again for each item it adds or changes there; a change
   made outside its update asks it again, once. */
#include "Testing.h"

#include <Foundation/NSAutoreleasePool.h>

#include <AppKit/NSApplication.h>
#include <AppKit/NSMenu.h>
#include <AppKit/NSMenuItem.h>

@interface Filler : NSObject
{
@public
  int calls;
}
@end

@implementation Filler
- (void) menuNeedsUpdate: (NSMenu *)menu
{
  NSMenuItem *item;

  calls++;
  if (calls > 20)
    {
      return;
    }
  while ([menu numberOfItems] > 0)
    {
      [menu removeItemAtIndex: 0];
    }
  item = [menu addItemWithTitle: @"One" action: NULL keyEquivalent: @""];
  [item setRepresentedObject: @"1"];
  item = [menu addItemWithTitle: @"Two" action: NULL keyEquivalent: @""];
  [item setRepresentedObject: @"2"];
  [item setEnabled: NO];
}
@end

int
main(int argc, const char **argv)
{
  START_SET("NSMenu -update and its delegate")

  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  NS_DURING
    {
      NSMenu *main = AUTORELEASE([[NSMenu alloc] initWithTitle: @"Main"]);
      NSMenuItem *holder = [main addItemWithTitle: @"Versions" action: NULL keyEquivalent: @""];
      NSMenu *menu = AUTORELEASE([[NSMenu alloc] initWithTitle: @"Versions"]);
      Filler *filler = AUTORELEASE([[Filler alloc] init]);

      [menu setDelegate: (id)filler];
      [main setSubmenu: menu forItem: holder];

      [menu update];
      PASS(filler->calls == 1, "an update asks the delegate once");
      PASS([menu numberOfItems] == 2
        && [[[menu itemAtIndex: 1] title] isEqualToString: @"Two"],
        "the delegate's items are the menu's");

      filler->calls = 0;
      [[menu itemAtIndex: 0] setTitle: @"Uno"];
      PASS(filler->calls == 1, "a change made outside the delegate's update asks it again, once");

      filler->calls = 0;
      [menu update];
      [menu update];
      PASS(filler->calls == 2, "each update asks it once");
    }
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException]
      || [[localException name] isEqualToString: @"NSWindowServerCommunicationException"])
      SKIP("No display available")
  NS_ENDHANDLER

  END_SET("NSMenu -update and its delegate")

  return 0;
}
