#import "Testing.h"
#import <Foundation/Foundation.h>
#import <AppKit/AppKit.h>

@interface PageView : NSView
{
@public
  NSRect seen[16];
  int count;
}
@end

@implementation PageView

- (BOOL) isFlipped
{
  return YES;
}

- (void) drawRect: (NSRect)dirty
{
  NSAffineTransform *ctm = [[NSGraphicsContext currentContext] GSCurrentCTM];
  NSPoint a = [ctm transformPoint: NSMakePoint(NSMinX(dirty), NSMinY(dirty))];
  NSPoint b = [ctm transformPoint: NSMakePoint(NSMaxX(dirty), NSMaxY(dirty))];

  if (count < 16)
    {
      seen[count++] = NSMakeRect(MIN(a.x, b.x), MIN(a.y, b.y),
                                 fabs(a.x - b.x), fabs(a.y - b.y));
    }
  [[NSColor blackColor] set];
  NSFrameRect(dirty);
}

@end

static BOOL
overlaps(NSRect a, NSRect b)
{
  return NSWidth(NSIntersectionRect(a, b)) > 1 && NSHeight(NSIntersectionRect(a, b)) > 1;
}

static BOOL
check(int nup, int pages)
{
  NSPrintInfo *info = [[NSPrintInfo alloc] initWithDictionary: nil];
  PageView *view;
  NSMutableData *data = [NSMutableData data];
  NSPrintOperation *operation;
  int i, j;
  BOOL inside = YES, apart = YES;
  NSMutableString *where = [NSMutableString string];
  NSSize sheet;

  [info setPaperSize: NSMakeSize(612, 792)];
  [info setLeftMargin: 0];
  [info setRightMargin: 0];
  [info setTopMargin: 0];
  [info setBottomMargin: 0];
  [[info dictionary] setObject: [NSNumber numberWithInt: nup]
                        forKey: NSPrintPagesPerSheet];
  view = [[PageView alloc] initWithFrame: NSMakeRect(0, 0, 612, 792 * pages)];
  operation = [NSPrintOperation PDFOperationWithView: view
                                          insideRect: [view bounds]
                                              toData: data
                                           printInfo: info];
  [operation setShowsPrintPanel: NO];
  if (![operation runOperation])
    {
      return NO;
    }
  PASS(view->count == pages, "nup %d: %d pages drawn (got %d)", nup, pages, view->count);
  sheet = NSMakeSize(612, 792);
  for (i = 0; i < view->count; i++)
    {
      NSRect r = view->seen[i];

      [where appendFormat: @" %@", NSStringFromRect(r)];
      if (NSMinX(r) < -1 || NSMinY(r) < -1 || NSMaxX(r) > sheet.width + 1
          || NSMaxY(r) > sheet.height + 1)
        {
          inside = NO;
        }
      for (j = i + 1; j < view->count && j / nup == i / nup; j++)
        {
          if (overlaps(r, view->seen[j]))
            {
              apart = NO;
            }
        }
    }
  PASS(inside, "nup %d: every page lies on the %gx%g sheet:%@", nup,
       sheet.width, sheet.height, where);
  PASS(apart, "nup %d: pages on one sheet do not overlap", nup);
  RELEASE(view);
  RELEASE(info);
  return YES;
}

int
main(void)
{
  CREATE_AUTORELEASE_POOL(pool);

  START_SET("NSPrintOperation pages per sheet")
  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqual: NSInternalInconsistencyException])
      SKIP("A GUI backend and display are required");
    [localException raise];
  NS_ENDHANDLER
  if (!check(2, 2))
    {
      SKIP("The PDF operation is not available")
    }
  check(4, 4);
  check(6, 6);
  check(8, 8);
  END_SET("NSPrintOperation pages per sheet")
  RELEASE(pool);
  return 0;
}
