/* A context menu ignores the release of the click that opened it.  When
 * tracking moved on into one of its submenus, the submenu ignored one more
 * release, so the first click on a submenu item did nothing.
 */
#include "Testing.h"

#include <Foundation/NSAutoreleasePool.h>
#include <Foundation/NSRunLoop.h>
#include <Foundation/NSTimer.h>
#include <Foundation/NSUserDefaults.h>
#include <AppKit/NSApplication.h>
#include <AppKit/NSEvent.h>
#include <AppKit/NSMenu.h>
#include <AppKit/NSMenuView.h>
#include <AppKit/NSWindow.h>
#include <GNUstepGUI/GSDisplayServer.h>

static int chosen = 0;
static BOOL secondClickNeeded = NO;

@interface Chooser : NSObject
@end

@implementation Chooser
- (void) choose: (id)sender
{
  chosen++;
}
@end

static void
postMouse(NSEventType type, NSWindow *window)
{
  NSEvent *e = [NSEvent mouseEventWithType: type
                                  location: NSZeroPoint
                             modifierFlags: 0
                                 timestamp: 0
                              windowNumber: [window windowNumber]
                                   context: nil
                               eventNumber: 0
                                clickCount: 1
                                  pressure: 0];

  [NSApp postEvent: e atStart: NO];
}

@interface Script : NSObject
{
@public
  NSWindow *submenuWindow;
  NSPoint itemPoint;
}
@end

@implementation Script
- (void) moveIntoSubmenu: (NSTimer *)t
{
  [GSCurrentServer() setMouseLocation: itemPoint onScreen: 0];
}

- (void) click: (NSTimer *)t
{
  postMouse(NSLeftMouseDown, submenuWindow);
  postMouse(NSLeftMouseUp, submenuWindow);
}

- (void) clickAgain: (NSTimer *)t
{
  secondClickNeeded = YES;
  [self click: t];
}
@end

static void
schedule(Script *script, SEL sel, NSTimeInterval delay)
{
  NSTimer *t = [NSTimer timerWithTimeInterval: delay
                                       target: script
                                     selector: sel
                                     userInfo: nil
                                      repeats: NO];

  [[NSRunLoop currentRunLoop] addTimer: t forMode: NSEventTrackingRunLoopMode];
}

int
main(int argc, char **argv)
{
  CREATE_AUTORELEASE_POOL(arp);

  START_SET("NSMenuView transient submenu click")

  [[NSUserDefaults standardUserDefaults] registerDefaults:
    [NSDictionary dictionaryWithObject: @"NSWindows95InterfaceStyle"
                                forKey: @"NSMenuInterfaceStyle"]];

  NS_DURING
    {
      [NSApplication sharedApplication];
    }
  NS_HANDLER
    {
      if ([[localException name]
            isEqualToString: NSInternalInconsistencyException])
        {
          SKIP("It looks like GNUstep backend is not yet installed")
        }
    }
  NS_ENDHANDLER

  Chooser *chooser = AUTORELEASE([Chooser new]);
  Script *script = AUTORELEASE([Script new]);
  NSMenu *submenu = AUTORELEASE([[NSMenu alloc] initWithTitle: @"Sub"]);
  NSMenu *menu = AUTORELEASE([[NSMenu alloc] initWithTitle: @"Context"]);
  id <NSMenuItem> item;

  item = [submenu addItemWithTitle: @"Choose me"
                            action: @selector(choose:)
                     keyEquivalent: @""];
  [item setTarget: chooser];
  [submenu addItemWithTitle: @"Another item"
                     action: @selector(choose:)
              keyEquivalent: @""];
  item = [menu addItemWithTitle: @"Submenu"
                         action: NULL
                  keyEquivalent: @""];
  [menu setSubmenu: submenu forItem: item];
  [menu addItemWithTitle: @"Other" action: NULL keyEquivalent: @""];

  NSMenuView *menuView = (NSMenuView *)[menu menuRepresentation];
  NSMenuView *submenuView = (NSMenuView *)[submenu menuRepresentation];

  [menu displayTransient];
  [[menu window] setFrameOrigin: NSMakePoint(100, 300)];
  [menuView setHighlightedItemIndex: 0];
  [menuView attachSubmenuForItemAtIndex: 0];
  [[submenu window] setFrameOrigin:
    NSMakePoint(NSMaxX([[menu window] frame]) + 20, 300)];
  PASS([menu isTransient] && [submenu isTransient],
       "the context menu and its submenu are transient");

  NSRect r = [submenuView rectOfItemAtIndex: 0];
  script->submenuWindow = [submenu window];
  script->itemPoint = [[submenu window] convertBaseToScreen:
    [submenuView convertPoint: NSMakePoint(NSMidX(r), NSMidY(r))
                       toView: nil]];

  NSRect first = [menuView rectOfItemAtIndex: 0];
  [GSCurrentServer() setMouseLocation:
    [[menu window] convertBaseToScreen:
      [menuView convertPoint: NSMakePoint(NSMidX(first), NSMidY(first))
                      toView: nil]]
                             onScreen: 0];

  /* The release of the right click that opened the context menu, then the
   * pointer moves into the submenu and clicks its first item once. */
  NSEvent *down = [NSEvent mouseEventWithType: NSRightMouseDown
                                     location: NSZeroPoint
                                modifierFlags: 0
                                    timestamp: 0
                                 windowNumber: [[menu window] windowNumber]
                                      context: nil
                                  eventNumber: 0
                                   clickCount: 1
                                     pressure: 0];
  NSEvent *up = [NSEvent mouseEventWithType: NSRightMouseUp
                                   location: NSZeroPoint
                              modifierFlags: 0
                                  timestamp: 0
                               windowNumber: [[menu window] windowNumber]
                                    context: nil
                                eventNumber: 0
                                 clickCount: 1
                                   pressure: 0];
  [NSApp postEvent: up atStart: NO];
  schedule(script, @selector(moveIntoSubmenu:), 0.3);
  schedule(script, @selector(click:), 0.8);
  schedule(script, @selector(clickAgain:), 2.0);

  [menuView mouseDown: down];

  PASS(chosen == 1, "the submenu item was chosen");
  PASS(secondClickNeeded == NO,
       "one click on a context submenu item chooses it");

  END_SET("NSMenuView transient submenu click")

  DESTROY(arp);
  return 0;
}
