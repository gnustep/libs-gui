#import "Testing.h"
#import <Foundation/NSAutoreleasePool.h>
#import <Foundation/NSGeometry.h>
#import <AppKit/NSApplication.h>
#import <AppKit/NSWindow.h>

@interface ZoomDelegate : NSObject
@end

@implementation ZoomDelegate
- (NSRect) windowWillUseStandardFrame: (NSWindow *)window
                         defaultFrame: (NSRect)defaultFrame
{
  return NSMakeRect(20, 20, 500, 400);
}
@end

int
main(int argc, const char **argv)
{
  START_SET("NSWindow zoom")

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
      ZoomDelegate *d = AUTORELEASE([[ZoomDelegate alloc] init]);
      NSRect before;
      NSRect zoomed;

      [w setDelegate: d];
      before = [w frame];

      [w zoom: nil];
      zoomed = [w frame];
      PASS(NSEqualRects(zoomed, before) == NO, "zoom changes the frame");

      [w zoom: nil];
      PASS(NSEqualRects([w frame], before),
        "a second zoom of a window without an autosave name restores its frame");

      [w zoom: nil];
      PASS(NSEqualRects([w frame], zoomed), "a third zoom zooms again");

      [w setDelegate: nil];
    }
  NS_HANDLER
    PASS(0, "zoom raised %s", [[localException description] UTF8String]);
  NS_ENDHANDLER

  END_SET("NSWindow zoom")
  return 0;
}
