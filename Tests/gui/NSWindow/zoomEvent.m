#import "Testing.h"
#import <Foundation/NSAutoreleasePool.h>
#import <Foundation/NSGeometry.h>
#import <AppKit/NSApplication.h>
#import <AppKit/NSEvent.h>
#import <AppKit/NSWindow.h>

@interface ZoomEventDelegate : NSObject
@end

@implementation ZoomEventDelegate
- (NSRect) windowWillUseStandardFrame: (NSWindow *)window
                         defaultFrame: (NSRect)defaultFrame
{
  return NSMakeRect(20, 20, 500, 400);
}
@end

int
main(int argc, const char **argv)
{
  START_SET("NSWindow zoom event")

  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  NS_DURING
    {
      NSWindow *w = AUTORELEASE([[NSWindow alloc]
        initWithContentRect: NSMakeRect(100, 100, 300, 200)
                  styleMask: NSWindowStyleMaskTitled
                            | NSWindowStyleMaskResizable
                    backing: NSBackingStoreBuffered
                      defer: NO]);
      ZoomEventDelegate *d = AUTORELEASE([[ZoomEventDelegate alloc] init]);
      NSRect before;
      NSEvent *e;

      [w setDelegate: d];
      before = [w frame];

      e = [NSEvent otherEventWithType: NSAppKitDefined
                             location: NSMakePoint(0, 0)
                        modifierFlags: 0
                            timestamp: 0
                         windowNumber: [w windowNumber]
                              context: nil
                              subtype: GSAppKitWindowZoom
                                data1: 0
                                data2: 0];
      [w sendEvent: e];
      PASS(NSEqualRects([w frame], before) == NO,
        "the window manager's zoom request zooms the window");
      PASS([w isZoomed], "the window is zoomed to the frame its delegate chose");

      [w setDelegate: nil];
    }
  NS_HANDLER
    PASS(0, "zoom raised %s", [[localException description] UTF8String]);
  NS_ENDHANDLER

  END_SET("NSWindow zoom event")
  return 0;
}
