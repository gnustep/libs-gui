#import "Testing.h"
#import <Foundation/Foundation.h>
#import <AppKit/AppKit.h>

static NSRect lastRect;
static int subDraws;

@interface InnerView : NSView
@end

@implementation InnerView

- (void) drawRect: (NSRect)dirty
{
  NSAffineTransform *ctm = [[NSGraphicsContext currentContext] GSCurrentCTM];
  NSPoint a = [ctm transformPoint: NSMakePoint(0, 0)];
  NSPoint b = [ctm transformPoint: NSMakePoint(NSWidth([self bounds]), NSHeight([self bounds]))];

  subDraws++;
  lastRect = NSMakeRect(MIN(a.x, b.x), MIN(a.y, b.y), fabs(a.x - b.x), fabs(a.y - b.y));
  [[NSColor blackColor] set];
  NSRectFill([self bounds]);
}

@end

@interface OldStyleView : NSView
{
@public
  int pages;
  int drawn;
}
@end

@implementation OldStyleView

- (BOOL) isFlipped
{
  return YES;
}

- (BOOL) knowsPagesFirst: (int *)first last: (int *)last
{
  *first = 1;
  *last = pages;
  return YES;
}

- (NSRect) rectForPage: (NSInteger)page
{
  return NSMakeRect(0, (page - 1) * 792, 612, 792);
}

- (void) drawRect: (NSRect)dirty
{
  drawn++;
  [[NSColor blackColor] set];
  NSFrameRect(dirty);
}

@end

@interface PageView : NSView
@end

@implementation PageView

- (BOOL) isFlipped
{
  return YES;
}

@end

static NSPrintInfo *
plainInfo(void)
{
  NSPrintInfo *info = [[NSPrintInfo alloc] initWithDictionary: nil];

  [info setPaperSize: NSMakeSize(612, 792)];
  [info setLeftMargin: 0];
  [info setRightMargin: 0];
  [info setTopMargin: 0];
  [info setBottomMargin: 0];
  return AUTORELEASE(info);
}

int
main(void)
{
  CREATE_AUTORELEASE_POOL(pool);
  OldStyleView *old;
  NSMutableData *data = [NSMutableData data];
  NSPrintOperation *operation;
  NSWindow *window;
  NSScrollView *scroll;
  PageView *page;
  InnerView *inner;

  START_SET("NSPrintOperation views that name their pages")
  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqual: NSInternalInconsistencyException])
      SKIP("A GUI backend and display are required");
    [localException raise];
  NS_ENDHANDLER

  old = [[OldStyleView alloc] initWithFrame: NSMakeRect(0, 0, 612, 792)];
  old->pages = 3;
  operation = [NSPrintOperation PDFOperationWithView: old
                                          insideRect: [old bounds]
                                              toData: data
                                           printInfo: plainInfo()];
  [operation setShowsPrintPanel: NO];
  PASS([operation runOperation], "view naming its pages through knowsPagesFirst:last: prints");
  PASS(old->drawn == 3, "the three named pages are printed (%d drawn)", old->drawn);

  window = [[NSWindow alloc] initWithContentRect: NSMakeRect(100, 100, 300, 300)
                                       styleMask: NSTitledWindowMask | NSResizableWindowMask
                                         backing: NSBackingStoreBuffered
                                           defer: NO];
  scroll = [[NSScrollView alloc] initWithFrame: NSMakeRect(0, 0, 300, 300)];
  [scroll setHasVerticalScroller: YES];
  page = [[PageView alloc] initWithFrame: NSMakeRect(0, 0, 612, 792)];
  inner = [[InnerView alloc] initWithFrame: NSMakeRect(50, 60, 200, 100)];
  [page addSubview: inner];
  [scroll setDocumentView: page];
  [[window contentView] addSubview: scroll];
  [[scroll contentView] scrollToPoint: NSMakePoint(0, 200)];
  [scroll reflectScrolledClipView: [scroll contentView]];
  [inner setFrameOrigin: NSMakePoint(50, 60)];
  data = [NSMutableData data];
  operation = [NSPrintOperation PDFOperationWithView: page
                                          insideRect: [page bounds]
                                              toData: data
                                           printInfo: plainInfo()];
  [operation setShowsPrintPanel: NO];
  PASS([operation runOperation], "a view inside a scrolled window prints");
  PASS(subDraws > 0 && fabs(NSMinX(lastRect) - 50) < 0.5
       && fabs(NSMinY(lastRect) - 632) < 0.5,
       "a subview of the printed view lands where it sits in the view (at %@)",
       NSStringFromRect(lastRect));
  END_SET("NSPrintOperation views that name their pages")
  RELEASE(pool);
  return 0;
}
