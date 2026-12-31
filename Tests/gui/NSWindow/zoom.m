#import "Testing.h"
#import <Foundation/NSAutoreleasePool.h>
#import <Foundation/NSGeometry.h>
#import <Foundation/NSUserDefaults.h>
#import <AppKit/NSApplication.h>
#import <AppKit/NSWindow.h>

@interface ZoomDelegate : NSObject
{
@public
  BOOL veto;
  NSRect asked;
}
@end

@implementation ZoomDelegate
- (NSRect) windowWillUseStandardFrame: (NSWindow *)window
                         defaultFrame: (NSRect)defaultFrame
{
  return NSMakeRect(20, 20, 500, 400);
}

- (BOOL) windowShouldZoom: (NSWindow *)window toFrame: (NSRect)newFrame
{
  asked = newFrame;
  return veto ? NO : YES;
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

      d->veto = YES;
      d->asked = NSZeroRect;
      [w zoom: nil];
      PASS(NSEqualRects(d->asked, before),
        "the delegate is asked about restoring the earlier frame");
      PASS(NSEqualRects([w frame], zoomed),
        "a vetoed restore leaves the window zoomed");

      d->veto = NO;
      [w zoom: nil];
      PASS(NSEqualRects([w frame], before),
        "the earlier frame is kept over a veto and restored later");

      {
        NSUserDefaults *defs = [NSUserDefaults standardUserDefaults];
        NSString *key = @"NSWindow Frame GSZoomTest";
        NSString *saved;
        NSWindow *a = AUTORELEASE([[NSWindow alloc]
          initWithContentRect: NSMakeRect(100, 100, 300, 200)
                    styleMask: NSWindowStyleMaskTitled
                              | NSWindowStyleMaskResizable
                      backing: NSBackingStoreBuffered
                        defer: NO]);

        [w setFrame: before display: NO];
        saved = [w stringWithSavedFrame];
        [a setDelegate: d];
        [a setFrameAutosaveName: @"GSZoomTest"];
        [a setFrame: zoomed display: NO];
        [defs setObject: saved forKey: key];

        d->veto = YES;
        d->asked = NSZeroRect;
        [a zoom: nil];
        PASS(NSEqualRects(d->asked, before),
          "the delegate is asked about restoring the autosaved frame");
        PASS(NSEqualRects([a frame], zoomed),
          "a vetoed restore of the autosaved frame leaves the window zoomed");

        d->veto = NO;
        [a zoom: nil];
        PASS(NSEqualRects([a frame], before),
          "the autosaved frame is restored once the delegate allows it");

        [a setDelegate: nil];
        [a setFrameAutosaveName: @""];
        [NSWindow removeFrameUsingName: @"GSZoomTest"];
      }

      [w setDelegate: nil];
    }
  NS_HANDLER
    PASS(0, "zoom raised %s", [[localException description] UTF8String]);
  NS_ENDHANDLER

  END_SET("NSWindow zoom")
  return 0;
}
