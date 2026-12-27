/* A scroller with no arrows has a knob slot that fills the scroller. The
   knob has to stay inside that slot at both ends, including when the arrows
   are not drawn at the same end. */
#include "Testing.h"

#include <Foundation/NSAutoreleasePool.h>
#include <Foundation/NSUserDefaults.h>
#include <Foundation/NSGeometry.h>

#include <AppKit/NSApplication.h>
#include <AppKit/NSScroller.h>

static BOOL
knobInsideSlot(NSScroller *s)
{
  NSRect slot = [s rectForPart: NSScrollerKnobSlot];
  NSRect knob = [s rectForPart: NSScrollerKnob];

  return NSMinY(knob) >= NSMinY(slot) - 0.01
    && NSMaxY(knob) <= NSMaxY(slot) + 0.01
    && NSHeight(knob) > 0.0;
}

int main()
{
  NSScroller *s;

  START_SET("NSScroller knob without arrows")

  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  [[NSUserDefaults standardUserDefaults]
    setBool: NO forKey: @"GSScrollerArrowsSameEnd"];

  NS_DURING
    {
      s = AUTORELEASE([[NSScroller alloc]
        initWithFrame: NSMakeRect(0, 0, 15, 200)]);
      [s setArrowsPosition: NSScrollerArrowsNone];
      [s setEnabled: YES];
      [s setKnobProportion: 0.1];

      [s setDoubleValue: 0.0];
      PASS(knobInsideSlot(s),
           "with no arrows, the knob at 0 stays inside the slot");
      [s setDoubleValue: 1.0];
      PASS(knobInsideSlot(s),
           "with no arrows, the knob at 1 stays inside the slot");
    }
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException]
      || [[localException name] isEqualToString: @"NSWindowServerCommunicationException"])
      SKIP("No display available")
  NS_ENDHANDLER

  END_SET("NSScroller knob without arrows")
  return 0;
}
