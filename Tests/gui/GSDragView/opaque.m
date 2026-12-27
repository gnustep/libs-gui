/* The drag window draws only the dragged image on a transparent
 * background, so it must say that it is not opaque.  A backend can then
 * give it smooth edges under a compositing manager instead of cutting it
 * to the image with a shape mask, which leaves the edges jagged.
 */
#import "Testing.h"
#import <Foundation/NSAutoreleasePool.h>
#import <AppKit/AppKit.h>
#import <GNUstepGUI/GSDragView.h>

int
main(int argc, const char **argv)
{
  CREATE_AUTORELEASE_POOL(arp);
  NSWindow *window;

  START_SET("GSDragView opaque")

  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      {
        SKIP("It looks like GNUstep backend is not yet installed")
      }
  NS_ENDHANDLER

  window = [[GSDragView sharedDragView] window];
  PASS(window != nil, "the shared drag view has a window");
  PASS([[window backgroundColor] alphaComponent] == 0.0,
       "the drag window has a transparent background");
  PASS([window isOpaque] == NO, "the drag window is not opaque");

  END_SET("GSDragView opaque")

  DESTROY(arp);
  return 0;
}
