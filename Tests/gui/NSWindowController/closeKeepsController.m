/* A window controller is still there when its closing window is ordered
   out, and goes once the window has closed: a document's, and one without
   a document that autoreleases itself when its window will close, its
   window not released when closed. */
#import "Testing.h"
#import <Foundation/NSAutoreleasePool.h>
#import <Foundation/NSGeometry.h>
#import <AppKit/NSApplication.h>
#import <AppKit/NSDocument.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSWindowController.h>

static BOOL	controllerGone = NO;
static int	orderedOut = 0;
static BOOL	goneWhenOrderedOut = NO;

@interface WatchedController : NSWindowController
@end

@implementation WatchedController
- (void) dealloc
{
  controllerGone = YES;
  [super dealloc];
}
@end

@interface WatchingWindow : NSWindow
@end

@implementation WatchingWindow
- (void) orderOut: (id)sender
{
  orderedOut++;
  goneWhenOrderedOut = goneWhenOrderedOut || controllerGone;
  [super orderOut: sender];
}
@end

@interface SelfReleasingController : WatchedController
@end

@implementation SelfReleasingController
- (void) windowWillClose: (NSNotification *)aNotification
{
  [self autorelease];
}
@end

@interface PlainDocument : NSDocument
@end

@implementation PlainDocument
@end

int
main(int argc, const char **argv)
{
  START_SET("NSWindowController lives while its window closes")

  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  {
    NSAutoreleasePool	*arp = [NSAutoreleasePool new];
    PlainDocument	*document = [[PlainDocument alloc] init];
    WatchingWindow	*window;
    WatchedController	*controller;

    window = [[WatchingWindow alloc]
      initWithContentRect: NSMakeRect(0, 0, 200, 120)
		styleMask: NSTitledWindowMask
		  backing: NSBackingStoreBuffered
		    defer: NO];
    controller = [[WatchedController alloc] initWithWindow: window];
    RELEASE(window);
    [document addWindowController: controller];
    RELEASE(controller);		/* the document's now */
    [window orderFront: nil];
    PASS([window isReleasedWhenClosed], "a document's window is released when closed")

    [document close];
    PASS(orderedOut > 0, "the window is ordered out as it closes")
    PASS(goneWhenOrderedOut == NO,
      "its controller is still there when it is ordered out")
    RELEASE(document);
    [arp release];
    PASS(controllerGone, "and goes once the window has closed")
  }

  controllerGone = NO;
  orderedOut = 0;
  goneWhenOrderedOut = NO;
  {
    NSAutoreleasePool		*arp = [NSAutoreleasePool new];
    WatchingWindow		*window;
    SelfReleasingController	*controller;

    window = [[WatchingWindow alloc]
      initWithContentRect: NSMakeRect(0, 0, 200, 120)
		styleMask: NSTitledWindowMask
		  backing: NSBackingStoreBuffered
		    defer: NO];
    controller = [[SelfReleasingController alloc] initWithWindow: window];
    [window setDelegate: controller];
    RELEASE(window);
    [window orderFront: nil];
    PASS([window isReleasedWhenClosed] == NO,
      "a window without a document is not released when closed")

    [controller close];
    PASS(orderedOut > 0, "the window is ordered out as it closes")
    PASS(goneWhenOrderedOut == NO,
      "a controller that autoreleases itself when its window will close"
      " is still there when the window is ordered out")
    [arp release];
    PASS(controllerGone, "and goes once the window has closed")
  }

  END_SET("NSWindowController lives while its window closes")
  return 0;
}
