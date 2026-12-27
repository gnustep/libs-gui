/* NSPrintOperation's didRunSelector passes the operation, success, and context
   to the delegate, matching Cocoa's printOperationDidRun:success:contextInfo:. */

#import "Testing.h"
#import <AppKit/AppKit.h>

static NSPrintOperation *theOperation = nil;
static int expectedContext = 42;
static NSPrintOperation *receivedOperation = nil;
static BOOL receivedSuccess = YES;
static void *receivedContext = NULL;

/* A print panel whose sheet ends at once with Cancel. */
@interface ReproPanel : NSPrintPanel
@end

@implementation ReproPanel

+ (id) allocWithZone: (NSZone *)zone
{
  return NSAllocateObject (self, 0, zone);
}

- (void) beginSheetWithPrintInfo: (NSPrintInfo *)printInfo
                  modalForWindow: (NSWindow *)docWindow
                        delegate: (id)delegate
                  didEndSelector: (SEL)didEndSelector
                     contextInfo: (void *)contextInfo
{
  void (*didEnd)(id, SEL, id, NSInteger, void *);

  didEnd = (void (*)(id, SEL, id, NSInteger, void *))
    [delegate methodForSelector: didEndSelector];
  didEnd (delegate, didEndSelector, self, NSCancelButton, contextInfo);
}

@end

@interface Delegate : NSObject
@end

@implementation Delegate

- (void) printOperationDidRun: (NSPrintOperation *)printOperation
                      success: (BOOL)success
                  contextInfo: (void *)contextInfo
{
  receivedOperation = printOperation;
  receivedSuccess = success;
  receivedContext = contextInfo;
}

@end

int
main (void)
{
  CREATE_AUTORELEASE_POOL(pool);

  START_SET("NSPrintOperation didRunSelector callback arguments")

  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqual: NSInternalInconsistencyException])
      SKIP("A GUI backend and display are required");
    [localException raise];
  NS_ENDHANDLER

  NS_DURING
    {
      NSWindow *window;
      NSView *view;
      Delegate *delegate;
      ReproPanel *panel;

      window = [[NSWindow alloc] initWithContentRect: NSMakeRect (100, 100, 300, 200)
                                           styleMask: NSTitledWindowMask
                                             backing: NSBackingStoreBuffered
                                               defer: NO];
      view = [[NSView alloc] initWithFrame: NSMakeRect (0, 0, 300, 200)];
      [window setContentView: view];
      [window orderFront: nil];
      delegate = [Delegate new];

      theOperation = [NSPrintOperation printOperationWithView: view];
      /* Exercise cancellation through ReproPanel, rather than bypassing it. */
      [theOperation setShowsPrintPanel: YES];
      [theOperation setShowsProgressPanel: NO];
      panel = [[ReproPanel alloc] init];
      [theOperation setPrintPanel: panel];
      [theOperation runOperationModalForWindow: window
                                      delegate: delegate
                                didRunSelector: @selector(printOperationDidRun:success:contextInfo:)
                                   contextInfo: &expectedContext];

      PASS (receivedOperation == theOperation,
            "the delegate receives the print operation (%p, expected %p)",
            receivedOperation, theOperation);
      PASS (receivedSuccess == NO,
            "the delegate receives whether printing succeeded (got %d, want 0)",
            (int)receivedSuccess);
      PASS (receivedContext == (void *)&expectedContext,
            "the delegate receives the contextInfo pointer (%p, expected %p)",
            receivedContext, (void *)&expectedContext);

      [panel release];
    }
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException]
        || [[localException name] isEqualToString: @"NSWindowServerCommunicationException"])
      SKIP("No display available");
    [localException raise];
  NS_ENDHANDLER

  END_SET("NSPrintOperation didRunSelector callback arguments")
  RELEASE(pool);
  return 0;
}