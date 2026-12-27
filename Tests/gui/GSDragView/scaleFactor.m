#import "Testing.h"
#import <Foundation/Foundation.h>
#import <AppKit/AppKit.h>
#import <GNUstepGUI/GSDragView.h>

@interface GSDragView (Private)
- (void) _setupWindowFor: (NSImage*)anImage
           mousePosition: (NSPoint)mPoint
           imagePosition: (NSPoint)iPoint;
- (void) _clearupWindow;
@end

/* The drag window is placed in device pixels, but the dragged image is
   sized in points: at a scale factor other than 1 the window must be the
   image size times the factor, or the image is cut off. */
int
main(int argc, const char **argv)
{
  CREATE_AUTORELEASE_POOL(arp);
  NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
  NSMutableDictionary *args;

  args = [[[defaults volatileDomainForName: NSArgumentDomain]
            mutableCopy] autorelease];
  if (args == nil)
    {
      args = [NSMutableDictionary dictionary];
    }
  [args setObject: @"1.5" forKey: @"GSScaleFactor"];
  [defaults removeVolatileDomainForName: NSArgumentDomain];
  [defaults setVolatileDomain: args forName: NSArgumentDomain];

  START_SET("GSDragView window size at a scale factor")

  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      {
        SKIP("It looks like GNUstep backend is not yet installed")
      }
  NS_ENDHANDLER

  {
    GSDragView *dragView = [GSDragView sharedDragView];
    NSWindow *window = [dragView window];
    NSImage *image = AUTORELEASE([[NSImage alloc]
      initWithSize: NSMakeSize(40, 30)]);
    CGFloat scale = [window userSpaceScaleFactor];
    NSRect frame;

    PASS(scale == 1.5, "drag window uses the GSScaleFactor of the test");

    [dragView _setupWindowFor: image
                mousePosition: NSMakePoint(110, 110)
                imagePosition: NSMakePoint(100, 100)];
    frame = [window frame];
    PASS(frame.size.width == 60 && frame.size.height == 45,
      "drag window is the image size in device pixels (got %gx%g)",
      frame.size.width, frame.size.height);
    PASS(NSEqualSizes([dragView frame].size, [image size]),
      "drag view covers the image in points");
    [dragView _clearupWindow];
  }

  END_SET("GSDragView window size at a scale factor")

  DESTROY(arp);
  return 0;
}
