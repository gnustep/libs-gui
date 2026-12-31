#include "Testing.h"

#include <objc/runtime.h>

#include <Foundation/NSAutoreleasePool.h>
#include <Foundation/NSDate.h>
#include <Foundation/NSRunLoop.h>
#include <AppKit/NSApplication.h>
#include <AppKit/NSEvent.h>
#include <AppKit/NSPanel.h>
#include <AppKit/NSScreen.h>
#include <AppKit/NSView.h>
#include <AppKit/NSWindow.h>

static NSPoint pointer;

static NSPoint
fakeMouseLocation(id self, SEL _cmd)
{
  return pointer;
}

static NSRect
fakeVisibleFrame(id self, SEL _cmd)
{
  return NSMakeRect(0, 0, 400, 200);
}

static void
spinRunLoop(void)
{
  [[NSRunLoop currentRunLoop]
    runUntilDate: [NSDate dateWithTimeIntervalSinceNow: 0.8]];
}

static void
movePointer(NSWindow *window, NSPoint p)
{
  [window sendEvent: [NSEvent mouseEventWithType: NSMouseMoved
					location: p
				   modifierFlags: 0
				       timestamp: 0
				    windowNumber: [window windowNumber]
					 context: nil
				     eventNumber: 0
				      clickCount: 0
					pressure: 0]];
}

static void
hover(NSWindow *window, NSPoint p)
{
  movePointer(window, NSMakePoint(390, 390));
  movePointer(window, p);
  spinRunLoop();
}

static NSWindow *
toolTipWindow(void)
{
  NSEnumerator	*e = [[NSApp windows] objectEnumerator];
  NSWindow	*w;

  while ((w = [e nextObject]) != nil)
    {
      if ([w isKindOfClass: NSClassFromString(@"GSTTPanel")]
	&& [w isVisible])
	{
	  return w;
	}
    }
  return nil;
}

static BOOL
onScreen(NSRect r)
{
  return NSContainsRect(NSMakeRect(0, 0, 400, 200), r);
}

static void
checkPlacement(NSWindow *window, NSView *view, NSString *tip, NSPoint p,
  const char *what)
{
  NSRect	r;

  pointer = p;
  [view setToolTip: tip];
  hover(window, NSMakePoint(20, 20));
  r = [toolTipWindow() frame];
  PASS(toolTipWindow() != nil && onScreen(r),
    "%s: the tool tip is on screen %s", what,
    [NSStringFromRect(r) UTF8String]);
  PASS(!NSPointInRect(p, r), "%s: the tool tip leaves the pointer free", what);
  [view setToolTip: nil];
}

int main()
{
  CREATE_AUTORELEASE_POOL(arp);

  START_SET("GSToolTips")

  NSWindow		*window;
  NSView		*view;
  NSView		*other;
  NSView		*empty;
  NSMutableString	*tall = [NSMutableString string];
  NSString		*wide;
  int			i;

  NS_DURING
    {
      [NSApplication sharedApplication];
    }
  NS_HANDLER
    {
      if ([[localException name]
	    isEqualToString: NSInternalInconsistencyException])
        SKIP("It looks like GNUstep backend is not yet installed")
    }
  NS_ENDHANDLER

  window = [[NSWindow alloc] initWithContentRect: NSMakeRect(0, 0, 400, 400)
				       styleMask: NSBorderlessWindowMask
					 backing: NSBackingStoreBuffered
					   defer: NO];
  view = [[NSView alloc] initWithFrame: NSMakeRect(0, 0, 100, 100)];
  other = [[NSView alloc] initWithFrame: NSMakeRect(200, 0, 100, 100)];
  empty = [[NSView alloc] initWithFrame: NSZeroRect];
  [[window contentView] addSubview: view];
  [[window contentView] addSubview: other];
  [[window contentView] addSubview: empty];
  [window orderFront: nil];

  [view setToolTip: @"Tip"];
  [other setToolTip: @"Other"];
  hover(window, NSMakePoint(20, 20));
  PASS(toolTipWindow() != nil, "a tool tip is shown");
  [other removeAllToolTips];
  PASS(toolTipWindow() != nil,
    "another view removing its tool tips keeps the tool tip");
  [other setToolTip: @"Other"];
  [other setToolTip: nil];
  PASS(toolTipWindow() != nil,
    "another view clearing its tool tip keeps the tool tip");
  [view removeAllToolTips];
  PASS(toolTipWindow() == nil, "the owner removing its tool tips hides it");

  [view setToolTip: @"Tip"];
  movePointer(window, NSMakePoint(390, 390));
  movePointer(window, NSMakePoint(20, 20));
  PASS([other addToolTipRect: [other bounds]
		       owner: @"Other"
		    userData: NULL] != -1,
    "a tool tip rectangle is accepted while another tip is pending");
  [view setToolTip: nil];
  [other removeAllToolTips];

  [empty setToolTip: @"Tip"];
  [empty setFrame: NSMakeRect(0, 200, 100, 100)];
  hover(window, NSMakePoint(20, 220));
  PASS(toolTipWindow() != nil,
    "a tool tip set on an empty view follows the view's size");
  [empty setToolTip: nil];

  method_setImplementation(
    class_getClassMethod([NSEvent class], @selector(mouseLocation)),
    (IMP)fakeMouseLocation);
  method_setImplementation(
    class_getInstanceMethod([NSScreen class], @selector(visibleFrame)),
    (IMP)fakeVisibleFrame);

  for (i = 0; i < 40; i++)
    {
      [tall appendString: @"A long line of tool tip text that has to wrap. "];
    }
  wide = @"A long line of tool tip text that has to wrap. "
    @"A long line of tool tip text that has to wrap.";

  checkPlacement(window, view, @"Tip", NSMakePoint(395, 5),
    "short tip in the bottom right corner");
  checkPlacement(window, view, wide, NSMakePoint(395, 5),
    "wide tip in the bottom right corner");
  checkPlacement(window, view, tall, NSMakePoint(100, 5),
    "tall tip, pointer near the bottom");
  checkPlacement(window, view, tall, NSMakePoint(100, 195),
    "tall tip, pointer near the top");
  checkPlacement(window, view, tall, NSMakePoint(200, 100),
    "tall tip, pointer in the middle");
  checkPlacement(window, view, tall, NSMakePoint(395, 100),
    "tall tip, pointer at the right edge");

  DESTROY(empty);
  DESTROY(other);
  DESTROY(view);
  DESTROY(window);

  END_SET("GSToolTips")

  DESTROY(arp);
  return 0;
}
