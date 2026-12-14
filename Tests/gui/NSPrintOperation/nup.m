#import "Testing.h"
#import <Foundation/Foundation.h>
#import <AppKit/AppKit.h>

@interface PageView : NSView
{
@public
  NSRect seen[16];
  int count;
  int sheetsBegun;
  int sheetsEnded;
}
@end

@implementation PageView

- (BOOL) isFlipped
{
  return YES;
}

- (void) beginPage: (int)ordinalNum
             label: (NSString *)aString
              bBox: (NSRect)pageRect
             fonts: (NSString *)fontNames
{
  sheetsBegun++;
  [super beginPage: ordinalNum label: aString bBox: pageRect fonts: fontNames];
}

- (void) drawSheetBorderWithSize: (NSSize)size
{
  sheetsEnded++;
  [super drawSheetBorderWithSize: size];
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

static NSRect
placement(int index, int nup, int columns, int rows, BOOL turned,
          CGFloat left, CGFloat right, CGFloat top, CGFloat bottom)
{
  NSSize sheet = turned ? NSMakeSize(792, 612) : NSMakeSize(612, 792);
  int column = (index % nup) % columns;
  int row = (index % nup) / columns;
  CGFloat cellWidth = sheet.width / columns;
  CGFloat cellHeight = sheet.height / rows;
  CGFloat scale = MIN(cellWidth / 612, cellHeight / 792);
  NSRect r;

  r.origin.x = column * cellWidth + (cellWidth - 612 * scale) / 2
    + left * scale;
  r.origin.y = sheet.height - (row + 1) * cellHeight
    + (cellHeight - 792 * scale) / 2 + bottom * scale;
  r.size.width = (612 - left - right) * scale;
  r.size.height = (792 - top - bottom) * scale;
  if (turned)
    {
      r = NSMakeRect(612 - NSMaxY(r), NSMinX(r), NSHeight(r), NSWidth(r));
    }
  return r;
}

static BOOL
matches(NSRect a, NSRect b)
{
  return fabs(NSMinX(a) - NSMinX(b)) < 1 && fabs(NSMinY(a) - NSMinY(b)) < 1
    && fabs(NSWidth(a) - NSWidth(b)) < 1
    && fabs(NSHeight(a) - NSHeight(b)) < 1;
}

static BOOL
check(int nup, int columns, int rows, BOOL turned, int pages,
      CGFloat left, CGFloat right, CGFloat top, CGFloat bottom)
{
  NSPrintInfo *info = [[NSPrintInfo alloc] initWithDictionary: nil];
  PageView *view;
  NSMutableData *data = [NSMutableData data];
  NSPrintOperation *operation;
  int sheets = (pages + nup - 1) / nup;
  int i;
  BOOL placed = YES;
  BOOL ran;
  NSMutableString *where = [NSMutableString string];

  [info setPaperSize: NSMakeSize(612, 792)];
  [info setLeftMargin: left];
  [info setRightMargin: right];
  [info setTopMargin: top];
  [info setBottomMargin: bottom];
  [[info dictionary] setObject: [NSNumber numberWithInt: nup]
                        forKey: NSPrintPagesPerSheet];
  view = [[PageView alloc] initWithFrame:
    NSMakeRect(0, 0, 612 - left - right, (792 - top - bottom) * pages)];
  operation = [NSPrintOperation PDFOperationWithView: view
                                          insideRect: [view bounds]
                                              toData: data
                                           printInfo: info];
  [operation setShowsPrintPanel: NO];
  ran = [operation runOperation];

  PASS(view->count == pages, "nup %d, %d pages: all drawn (got %d)",
       nup, pages, view->count);
  PASS(view->sheetsBegun == sheets && view->sheetsEnded == sheets,
       "nup %d, %d pages: %d sheets begun and ended (got %d and %d)",
       nup, pages, sheets, view->sheetsBegun, view->sheetsEnded);
  for (i = 0; i < view->count; i++)
    {
      [where appendFormat: @" %@", NSStringFromRect(view->seen[i])];
      if (!matches(view->seen[i], placement(i, nup, columns, rows, turned,
                                            left, right, top, bottom)))
        {
          placed = NO;
        }
    }
  PASS(placed, "nup %d, %d pages, margins %g %g %g %g: pages in place:%@",
       nup, pages, left, right, top, bottom, where);
  RELEASE(view);
  RELEASE(info);
  return ran;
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

  PASS(check(1, 1, 1, NO, 1, 0, 0, 0, 0), "single page prints");
  PASS(check(1, 1, 1, NO, 3, 36, 18, 54, 72), "single pages with margins print");

  PASS(check(2, 2, 1, YES, 2, 0, 0, 0, 0), "2 per sheet prints");
  PASS(check(4, 2, 2, NO, 4, 0, 0, 0, 0), "4 per sheet prints");
  PASS(check(6, 3, 2, YES, 6, 0, 0, 0, 0), "6 per sheet prints");
  PASS(check(8, 4, 2, YES, 8, 0, 0, 0, 0), "8 per sheet prints");

  PASS(check(2, 2, 1, YES, 2, 36, 18, 54, 72), "2 per sheet with margins prints");
  PASS(check(4, 2, 2, NO, 4, 36, 18, 54, 72), "4 per sheet with margins prints");

  PASS(check(2, 2, 1, YES, 3, 36, 18, 54, 72), "2 per sheet, 3 pages prints");
  PASS(check(4, 2, 2, NO, 6, 36, 18, 54, 72), "4 per sheet, 6 pages prints");
  PASS(check(6, 3, 2, YES, 14, 0, 0, 0, 0), "6 per sheet, 14 pages prints");

  END_SET("NSPrintOperation pages per sheet")
  RELEASE(pool);
  return 0;
}
