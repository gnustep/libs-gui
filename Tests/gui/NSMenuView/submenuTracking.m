/* Runs the real menu tracking loop with a submenu that covers part of the
 * menu it came from.  A pointer over the submenu's border hits no item there
 * but does hit one in the covered menu; the two menus must not keep handing
 * tracking to each other.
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
#include <GNUstepGUI/GSTheme.h>
#include <objc/runtime.h>

#define PADDING 10.0
#define MAX_DEPTH 20

@interface NSMenuView (TrackingPrivate)
- (BOOL) _trackWithEvent: (NSEvent *)event
        startingMenuView: (NSMenuView *)mainWindowMenuView
         finishOnMouseUp: (BOOL)finishOnMouseUp;
@end

@interface PadTheme : GSTheme
@end

@implementation PadTheme
- (NSString *) name
{
  return @"PadTheme";
}

- (NSEdgeInsets) menuItemAreaInsets
{
  return NSEdgeInsetsMake(PADDING, PADDING, PADDING, PADDING);
}
@end

@interface Chooser : NSObject
{
@public
  int submenuChoices;
  int parentChoices;
}
@end

@implementation Chooser
- (void) chooseInSubmenu: (id)sender
{
  submenuChoices++;
}

- (void) chooseInParent: (id)sender
{
  parentChoices++;
}
@end

/* The original method always runs; the depth limit only turns an endless
 * recursion into a failed test instead of a crash. */
static IMP originalTrack;
static NSMenuView *tracker;
static int depth;
static BOOL tooDeep;

static BOOL
countingTrack(id self, SEL _cmd, NSEvent *event, NSMenuView *main, BOOL finish)
{
  BOOL result;

  if (depth >= MAX_DEPTH)
    {
      tooDeep = YES;
      return YES;
    }
  depth++;
  tracker = self;
  result = ((BOOL (*)(id, SEL, NSEvent *, NSMenuView *, BOOL))originalTrack)
    (self, _cmd, event, main, finish);
  depth--;
  return result;
}

static Chooser *chooser;
static NSMenu *menu;
static NSMenu *submenu;
static NSMenuView *menuView;
static NSMenuView *submenuView;

static void
postMouse(NSEventType type)
{
  [NSApp postEvent: [NSEvent mouseEventWithType: type
                                       location: NSZeroPoint
                                  modifierFlags: 0
                                      timestamp: 0
                                   windowNumber: 0
                                        context: nil
                                    eventNumber: 0
                                     clickCount: 1
                                       pressure: 0]
           atStart: NO];
}

static void
click(void)
{
  postMouse(NSLeftMouseDown);
  postMouse(NSLeftMouseUp);
}

static NSRect
itemRect(NSMenuView *view, NSInteger index)
{
  NSRect r = [view convertRect: [view rectOfItemAtIndex: index] toView: nil];

  r.origin = [[view window] convertBaseToScreen: r.origin];
  return r;
}

static NSPoint
center(NSRect r)
{
  return NSMakePoint(NSMidX(r), NSMidY(r));
}

static NSPoint
leftPart(NSRect r)
{
  return NSMakePoint(NSMinX(r) + 5, NSMidY(r));
}

static void
movePointer(NSPoint p)
{
  [GSCurrentServer() setMouseLocation: p onScreen: 0];
}

static BOOL
hitsItem(NSMenuView *view, NSPoint p)
{
  NSPoint base = [[view window] convertScreenToBase: p];

  return [view indexOfItemAtPoint: [view convertPoint: base fromView: nil]]
    != -1;
}

/* A point on the submenu's border that covers the second item of the menu. */
static NSPoint
borderPoint(void)
{
  NSRect frame = [[submenu window] frame];

  return NSMakePoint(NSMinX(frame) + PADDING / 2, NSMinY(frame) + PADDING / 2);
}

typedef void (*Step)(void);

@interface Script : NSObject
{
@public
  const Step *steps;
  int next;
  int idle;
  BOOL timedOut;
}
@end

@implementation Script
- (void) step: (NSTimer *)t
{
  if (steps[next] != NULL)
    {
      steps[next++]();
    }
  else if (++idle > 5)
    {
      timedOut = YES;
      click();
    }
}
@end

/* Tracks from the menu while the steps run one after the other; a script
 * whose last step does not end tracking is reported as timed out. */
static BOOL
runScript(NSEventType downType, NSEventType upType, const Step *steps)
{
  Script *script = AUTORELEASE([Script new]);
  NSTimer *timer = [NSTimer timerWithTimeInterval: 0.3
                                           target: script
                                         selector: @selector(step:)
                                         userInfo: nil
                                          repeats: YES];
  NSEvent *down = [NSEvent mouseEventWithType: downType
                                     location: NSZeroPoint
                                modifierFlags: 0
                                    timestamp: 0
                                 windowNumber: [[menuView window] windowNumber]
                                      context: nil
                                  eventNumber: 0
                                   clickCount: 1
                                     pressure: 0];

  script->steps = steps;
  depth = 0;
  tooDeep = NO;
  tracker = nil;
  postMouse(upType);
  [[NSRunLoop currentRunLoop] addTimer: timer
                               forMode: NSEventTrackingRunLoopMode];
  [menuView mouseDown: down];
  [timer invalidate];
  [NSApp discardEventsMatchingMask: NSAnyEventMask beforeEvent: nil];
  return script->timedOut == NO;
}

static void
buildMenus(void)
{
  int i;

  submenu = AUTORELEASE([[NSMenu alloc] initWithTitle: @"Sub"]);
  menu = AUTORELEASE([[NSMenu alloc] initWithTitle: @"Menu"]);
  for (i = 0; i < 3; i++)
    {
      [[submenu addItemWithTitle: @"Submenu item with a long title"
                          action: @selector(chooseInSubmenu:)
                   keyEquivalent: @""] setTarget: chooser];
      [[menu addItemWithTitle: @"Menu item with a long title"
                       action: @selector(chooseInParent:)
                keyEquivalent: @""] setTarget: chooser];
    }
  [menu setSubmenu: submenu forItem: [menu itemAtIndex: 0]];
  menuView = (NSMenuView *)[menu menuRepresentation];
  submenuView = (NSMenuView *)[submenu menuRepresentation];
  chooser->submenuChoices = 0;
  chooser->parentChoices = 0;
}

/* Opens the submenu with its lower left border over the middle of the second
 * item of the menu, which leaves the left part of the first item and the
 * whole third item of a vertical menu uncovered. */
static void
openOverlappingSubmenu(void)
{
  NSPoint p;

  [menuView setHighlightedItemIndex: 0];
  [menuView attachSubmenuForItemAtIndex: 0];
  p = center(itemRect(menuView, 1));
  [[submenu window] setFrameOrigin:
    NSMakePoint(p.x - PADDING / 2, p.y - PADDING / 2)];
  movePointer(leftPart(itemRect(menuView, 0)));
}

static void
openContextMenu(void)
{
  buildMenus();
  [menu displayTransient];
  [[menu window] setFrameOrigin: NSMakePoint(100, 300)];
  openOverlappingSubmenu();
}

static NSMenuView *trackerSeen;
static BOOL submenuVisible;
static NSInteger highlightSeen;

static void
moveToBorder(void)
{
  movePointer(borderPoint());
}

static void
moveToSubmenuItem(void)
{
  movePointer(center(itemRect(submenuView, 1)));
}

static void
moveToUncoveredParentItem(void)
{
  movePointer(leftPart(itemRect(menuView, 0)));
}

static void
moveToLastParentItem(void)
{
  movePointer(center(itemRect(menuView, 2)));
}

static void
observe(void)
{
  trackerSeen = tracker;
  submenuVisible = [[submenu window] isVisible];
  highlightSeen = [tracker highlightedItemIndex];
}

int
main(int argc, char **argv)
{
  CREATE_AUTORELEASE_POOL(arp);

  START_SET("NSMenuView submenu tracking")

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

  static const Step border[] = { moveToBorder, observe, click, NULL };
  static const Step borderThenItem[]
    = { moveToBorder, moveToSubmenuItem, observe, click, NULL };
  static const Step item[] = { moveToSubmenuItem, observe, click, NULL };
  static const Step ancestor[]
    = { moveToSubmenuItem, moveToUncoveredParentItem, observe,
        moveToLastParentItem, click, NULL };
  Method m = class_getInstanceMethod([NSMenuView class],
    @selector(_trackWithEvent:startingMenuView:finishOnMouseUp:));
  BOOL finished;

  [GSTheme setTheme: AUTORELEASE([[PadTheme alloc] initWithBundle: nil])];
  originalTrack = method_setImplementation(m, (IMP)countingTrack);
  chooser = [Chooser new];

  openContextMenu();
  PASS([menu isTransient] && [submenu isTransient],
       "the context menu and its submenu are transient");
  PASS(!hitsItem(submenuView, borderPoint())
       && hitsItem(menuView, borderPoint()),
       "the submenu's border covers an item of the context menu");
  finished = runScript(NSRightMouseDown, NSRightMouseUp, border);
  PASS(!tooDeep, "tracking does not recurse over the submenu's border");
  PASS(finished && trackerSeen == submenuView && submenuVisible
       && highlightSeen == -1,
       "the submenu keeps tracking over its border");
  PASS(chooser->submenuChoices == 0 && chooser->parentChoices == 0,
       "a click on the submenu's border chooses nothing");

  openContextMenu();
  finished = runScript(NSRightMouseDown, NSRightMouseUp, borderThenItem);
  PASS(finished && !tooDeep && highlightSeen == 1
       && chooser->submenuChoices == 1 && chooser->parentChoices == 0,
       "a submenu item can be chosen after crossing the border");

  openContextMenu();
  PASS(NSMouseInRect(center(itemRect(submenuView, 1)),
                     [[submenu window] frame], NO)
       && NSIntersectsRect([[submenu window] frame], [[menu window] frame]),
       "the submenu overlaps the context menu");
  finished = runScript(NSRightMouseDown, NSRightMouseUp, item);
  PASS(finished && !tooDeep && trackerSeen == submenuView
       && chooser->submenuChoices == 1 && chooser->parentChoices == 0,
       "one click chooses an item of the overlapping submenu");

  openContextMenu();
  finished = runScript(NSRightMouseDown, NSRightMouseUp, ancestor);
  PASS(trackerSeen == menuView && highlightSeen == 0 && submenuVisible,
       "tracking returns to the uncovered part of the context menu");
  PASS(finished && !tooDeep
       && chooser->submenuChoices == 0 && chooser->parentChoices == 1,
       "an item of the context menu can be chosen after returning to it");

  buildMenus();
  [menuView setHorizontal: YES];
  NSWindow *window = AUTORELEASE([[NSWindow alloc]
    initWithContentRect: NSMakeRect(100, 200, 700, 200)
              styleMask: NSBorderlessWindowMask
                backing: NSBackingStoreBuffered
                  defer: NO]);
  [window setReleasedWhenClosed: NO];
  [menuView removeFromSuperview];
  [menuView sizeToFit];
  [menuView setFrameOrigin: NSMakePoint(0, 150)];
  [[window contentView] addSubview: menuView];
  [window orderFront: nil];
  openOverlappingSubmenu();
  PASS(!hitsItem(submenuView, borderPoint())
       && hitsItem(menuView, borderPoint()),
       "the submenu's border covers an item of the menu bar in a window");
  finished = runScript(NSLeftMouseDown, NSLeftMouseUp, border);
  PASS(finished && !tooDeep && trackerSeen == submenuView && submenuVisible,
       "the submenu keeps tracking over its border above the menu bar");

  method_setImplementation(m, originalTrack);
  RELEASE(chooser);

  END_SET("NSMenuView submenu tracking")

  DESTROY(arp);
  return 0;
}
