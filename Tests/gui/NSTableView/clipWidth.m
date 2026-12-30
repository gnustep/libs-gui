/* A table in a scroll view is at least as wide as the clip view, also when its
   columns are not: rows can be selected, clicked and drawn past the last
   column, where there is no column (-1).  The frames, the clicked row and
   column, the selection and the actions match AppKit (checked on a macOS
   runner; not checked there: a single click without columns, and drawing).
   The clicks are delivered as real events, so this needs a window
   server and keeps the usual START_SET / SKIP guard. */
#import "Testing.h"
#import "../GSRenderTest.h"

#define CLIP_WIDTH 400.0
#define SAME(a, b) (fabs((double)(a) - (double)(b)) < 0.001)

@interface Recorder : NSObject
{
@public
  int actions;
  int doubleActions;
  NSInteger clickedRow;
  NSInteger clickedColumn;
}
@end

@implementation Recorder
- (void) reset
{
  actions = 0;
  doubleActions = 0;
  clickedRow = -2;
  clickedColumn = -2;
}
- (void) action: (id)sender
{
  actions++;
  clickedRow = [sender clickedRow];
  clickedColumn = [sender clickedColumn];
}
- (void) doubleAction: (id)sender
{
  doubleActions++;
  clickedRow = [sender clickedRow];
  clickedColumn = [sender clickedColumn];
}
- (NSInteger) numberOfRowsInTableView: (NSTableView *)tv
{
  return 4;
}
- (id) tableView: (NSTableView *)tv
  objectValueForTableColumn: (NSTableColumn *)col
             row: (NSInteger)row
{
  return @"x";
}
@end

static NSWindow *window;
static NSScrollView *scrollView;
static NSTableView *table;
static Recorder *recorder;

/* Creates a table with columns which can't fill the clip view. */
static void
makeTable(NSUInteger columns, CGFloat width, CGFloat maxWidth)
{
  NSUInteger i;

  recorder = AUTORELEASE([Recorder new]);
  [recorder reset];
  window = AUTORELEASE([[NSWindow alloc]
    initWithContentRect: NSMakeRect(0, 0, 700, 150)
              styleMask: NSTitledWindowMask
                backing: NSBackingStoreBuffered
                  defer: NO]);
  [window setReleasedWhenClosed: NO];
  scrollView = AUTORELEASE([[NSScrollView alloc]
    initWithFrame: NSMakeRect(0, 0, CLIP_WIDTH, 150)]);
  table = AUTORELEASE([[NSTableView alloc]
    initWithFrame: NSMakeRect(0, 0, 100, 100)]);
  for (i = 0; i < columns; i++)
    {
      NSString *identifier = [NSString stringWithFormat: @"%d", (int)i];
      NSTableColumn *column = AUTORELEASE([[NSTableColumn alloc]
        initWithIdentifier: identifier]);

      [column setMinWidth: width];
      [column setMaxWidth: maxWidth];
      [column setWidth: width];
      [column setEditable: NO];
      [table addTableColumn: column];
    }
  [table setRowHeight: 18.0];
  [table setDataSource: (id)recorder];
  [table setTarget: recorder];
  [table setAction: @selector(action:)];
  [table setDoubleAction: @selector(doubleAction:)];
  [scrollView setDocumentView: table];
  [[window contentView] addSubview: scrollView];
  [table reloadData];
}

static CGFloat
clipWidth(void)
{
  return NSWidth([[scrollView contentView] bounds]);
}

static BOOL
fillsClipView(void)
{
  return SAME(NSWidth([table frame]), clipWidth())
    && SAME(NSWidth([[table headerView] frame]), clipWidth())
    && SAME(NSWidth([table rectOfRow: 0]), clipWidth());
}

static void
resizeTo(CGFloat width)
{
  [scrollView setFrameSize: NSMakeSize(width, 150)];
}

/* Like GSClick(), with a click count. */
static void
click(CGFloat x, NSInteger row, NSInteger clickCount)
{
  NSRect rect = [table rectOfRow: row];
  NSPoint p = [table convertPoint: NSMakePoint(x, NSMidY(rect)) toView: nil];
  NSEvent *down = [NSEvent mouseEventWithType: NSLeftMouseDown
    location: p modifierFlags: 0 timestamp: 0
    windowNumber: [window windowNumber] context: nil eventNumber: 1
    clickCount: clickCount pressure: 1.0];
  NSEvent *up = [NSEvent mouseEventWithType: NSLeftMouseUp
    location: p modifierFlags: 0 timestamp: 0
    windowNumber: [window windowNumber] context: nil eventNumber: 2
    clickCount: clickCount pressure: 1.0];
  NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow: 1.0];
  NSEvent *e;

  [recorder reset];
  [window makeKeyAndOrderFront: nil];
  [NSApp postEvent: down atStart: NO];
  [NSApp postEvent: up atStart: NO];
  while ([deadline timeIntervalSinceNow] > 0
    && (e = [NSApp nextEventMatchingMask: NSAnyEventMask
                               untilDate: [NSDate dateWithTimeIntervalSinceNow: 0.05]
                                  inMode: NSDefaultRunLoopMode
                                 dequeue: YES]) != nil)
    {
      [NSApp sendEvent: e];
    }
}

/* Single and double clicks near the right edge, where there is no column. */
static void
testClicksPastColumns(const char *name)
{
  CGFloat x = clipWidth() - 5;

  PASS([table columnAtPoint: NSMakePoint(x, 5)] == -1,
    "%s: there is no column past the last one", name);

  click(x, 1, 1);
  PASS([table selectedRow] == 1 && [table numberOfSelectedRows] == 1,
    "%s: clicking past the last column selects the row", name);
  PASS(recorder->actions == 1 && recorder->doubleActions == 0,
    "%s: clicking past the last column sends the action", name);
  PASS(recorder->clickedRow == 1 && recorder->clickedColumn == -1,
    "%s: the action has the clicked row and no clicked column", name);

  click(x, 1, 2);
  PASS([table selectedRow] == 1 && [table editedRow] == -1,
    "%s: double clicking past the last column keeps the selection", name);
  PASS(recorder->doubleActions == 1 && recorder->actions == 0,
    "%s: double clicking past the last column sends the double action", name);
  PASS(recorder->clickedRow == 1 && recorder->clickedColumn == -1,
    "%s: the double action has the clicked row and no clicked column", name);
}

/* The selection is drawn up to the right edge. */
static void
testSelectionDrawing(const char *name)
{
  NSView *contentView = [window contentView];
  NSBitmapImageRep *rep;
  NSColor *selected;
  NSColor *other;
  NSPoint p;
  CGFloat x = clipWidth() - 5;

  [table selectRowIndexes: [NSIndexSet indexSetWithIndex: 1]
     byExtendingSelection: NO];
  rep = GSRenderWindow(window);
  p = [table convertPoint: NSMakePoint(x, NSMidY([table rectOfRow: 1]))
                   toView: contentView];
  selected = [rep colorAtX: (NSInteger)p.x
                         y: [rep pixelsHigh] - 1 - (NSInteger)p.y];
  p = [table convertPoint: NSMakePoint(x, NSMidY([table rectOfRow: 3]))
                   toView: contentView];
  other = [rep colorAtX: (NSInteger)p.x
                      y: [rep pixelsHigh] - 1 - (NSInteger)p.y];
  PASS(selected != nil && other != nil && ![selected isEqual: other],
    "%s: the selection is drawn past the last column", name);
}

int
main(int argc, const char **argv)
{
  int mode;

  START_SET("NSTableView clip width")

  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  NS_DURING
    {
      for (mode = 0; mode < 2; mode++)
        {
          const char *name = (mode == 1) ? "autoresizing" : "fixed";

          /* Columns at their maximum widths */
          makeTable(3, 60, 80);
          [table setAutoresizesAllColumnsToFit: (mode == 1)];
          PASS(fillsClipView(), "%s: the table fills the clip view", name);
          resizeTo(600);
          PASS(fillsClipView() && clipWidth() > CLIP_WIDTH,
            "%s: the table follows a wider clip view", name);
          PASS([[[table tableColumns] lastObject] width] <= 80,
            "%s: the columns stay within their maximum width", name);
          resizeTo(300);
          PASS(fillsClipView(),
            "%s: the table follows a narrower clip view", name);
          resizeTo(100);
          PASS(NSWidth([table frame]) > clipWidth()
            && NSWidth([table frame]) >= NSMaxX([table rectOfColumn: 2]),
            "%s: the table is never narrower than its columns", name);
          resizeTo(CLIP_WIDTH);
          PASS(fillsClipView(),
            "%s: the table fills the clip view again", name);

          click(NSMidX([table rectOfColumn: 0]), 2, 1);
          PASS([table selectedRow] == 2 && recorder->actions == 1
            && recorder->clickedColumn == 0,
            "%s: clicking a column still reports that column", name);
          testClicksPastColumns(name);
          testSelectionDrawing(name);
        }

      makeTable(3, 60, 80);
      [[[table tableColumns] objectAtIndex: 2] setHidden: YES];
      [table tile];
      PASS(fillsClipView(),
        "last column hidden: the table fills the clip view");
      testClicksPastColumns("last column hidden");

      makeTable(3, 60, 80);
      [[[table tableColumns] objectAtIndex: 1] setHidden: YES];
      [table tile];
      PASS(fillsClipView(),
        "middle column hidden: the table fills the clip view");
      testClicksPastColumns("middle column hidden");

      /* No columns at all: there are still rows. */
      makeTable(0, 0, 0);
      PASS(fillsClipView(), "no columns: the table fills the clip view");
      resizeTo(600);
      PASS(fillsClipView() && clipWidth() > CLIP_WIDTH,
        "no columns: the table follows a wider clip view");
      resizeTo(CLIP_WIDTH);
      PASS(fillsClipView(),
        "no columns: the table follows a narrower clip view");
      testClicksPastColumns("no columns");
      testSelectionDrawing("no columns");
      PASS(NSIsEmptyRect([table rectOfColumn: 0]),
        "no columns: there is no rect for the first column");

      /* The same after removing the last column */
      makeTable(1, 60, 80);
      [table removeTableColumn: [[table tableColumns] lastObject]];
      PASS(fillsClipView(),
        "last column removed: the table fills the clip view");
      testClicksPastColumns("last column removed");
      testSelectionDrawing("last column removed");
    }
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException]
      || [[localException name] isEqualToString: @"NSWindowServerCommunicationException"])
      SKIP("No display available")
    else
      [localException raise];
  NS_ENDHANDLER

  END_SET("NSTableView clip width")

  return 0;
}
