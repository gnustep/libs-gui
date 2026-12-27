/* -viewAtColumn:row:makeIfNecessary: puts a view it makes in the table, in
   its row's view at the row's rectangle, as drawing the row does: a view
   asked for before the table is drawn is one that can be shown, edited and
   found again.  As on macOS, a view made for a row out of sight is placed
   too, and the table removes it once the run loop has turned, unless it
   holds the window's first responder. */
#import "Testing.h"
#import <Foundation/Foundation.h>
#import <AppKit/AppKit.h>

@interface Cells : NSObject
@end

@implementation Cells
- (NSInteger) numberOfRowsInTableView: (NSTableView *)tableView
{
  return 50;
}

- (NSView *) tableView: (NSTableView *)tableView
    viewForTableColumn: (NSTableColumn *)column
                   row: (NSInteger)row
{
  NSTableCellView *view = AUTORELEASE([[NSTableCellView alloc]
    initWithFrame: NSMakeRect(0, 0, 100, 17)]);
  NSTextField     *field = AUTORELEASE([[NSTextField alloc]
    initWithFrame: NSMakeRect(0, 0, 100, 17)]);

  [view addSubview: field];
  [view setTextField: field];
  return view;
}
@end

int main()
{
  START_SET("NSTableView viewAtColumn:row:makeIfNecessary:")

  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name]
      isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  NSWindow              *window;
  NSScrollView          *scrollView;
  NSTableView           *table;
  NSTableColumn         *column;
  NSTableCellView       *prototype;
  Cells                 *cells = AUTORELEASE([Cells new]);
  NSView                *view;
  NSTableRowView        *rowView;
  NSTableCellView       *hidden;
  NSTableRowView        *hiddenRowView;
  NSTableCellView       *editing;
  NSTableRowView        *editingRowView;

  window = AUTORELEASE([[NSWindow alloc]
    initWithContentRect: NSMakeRect(0, 0, 200, 100)
              styleMask: NSTitledWindowMask
                backing: NSBackingStoreBuffered
                  defer: YES]);
  scrollView = AUTORELEASE([[NSScrollView alloc]
    initWithFrame: NSMakeRect(0, 0, 200, 100)]);
  table = AUTORELEASE([[NSTableView alloc]
    initWithFrame: NSMakeRect(0, 0, 200, 100)]);
  column = AUTORELEASE([[NSTableColumn alloc] initWithIdentifier: @"Column"]);
  prototype = AUTORELEASE([[NSTableCellView alloc]
    initWithFrame: NSMakeRect(0, 0, 100, 17)]);
  [prototype setIdentifier: @"Cell"];
  [column setValue: [NSArray arrayWithObject: prototype]
            forKey: @"prototypeCellViews"];
  [table addTableColumn: column];
  [table setDelegate: (id)cells];
  [table setDataSource: (id)cells];
  [scrollView setDocumentView: table];
  [window setContentView: scrollView];

  view = [table viewAtColumn: 0 row: 1 makeIfNecessary: YES];
  rowView = [table rowViewAtRow: 1 makeIfNecessary: NO];

  PASS(view != nil && rowView != nil && [view superview] == rowView,
    "a view made is in its row's view")
  PASS([rowView superview] == table, "which is in the table")
  PASS(NSEqualRects([rowView frame], [table rectOfRow: 1]),
    "at its row's rectangle")
  PASS([view window] == window, "and so in its window")
  PASS([table viewAtColumn: 0 row: 1 makeIfNecessary: NO] == view,
    "and it is the view found again")

  hidden = RETAIN([table viewAtColumn: 0 row: 40 makeIfNecessary: YES]);
  hiddenRowView = RETAIN([table rowViewAtRow: 40 makeIfNecessary: NO]);
  editing = [table viewAtColumn: 0 row: 45 makeIfNecessary: YES];
  editingRowView = [table rowViewAtRow: 45 makeIfNecessary: NO];
  [window makeFirstResponder: [editing textField]];

  PASS(NSIntersectsRect([table visibleRect], [table rectOfRow: 40]) == NO,
    "row 40 is out of sight")
  PASS([hidden superview] == hiddenRowView
    && [hiddenRowView superview] == table
    && NSEqualRects([hiddenRowView frame], [table rectOfRow: 40]),
    "a view made for a row out of sight is in its row's view in the table")
  PASS([table rowForView: hidden] == 40, "and is found in its row")

  [[NSRunLoop currentRunLoop]
    runUntilDate: [NSDate dateWithTimeIntervalSinceNow: 0.1]];

  PASS([hiddenRowView superview] == nil && [hidden window] == nil,
    "once the run loop has turned, the row out of sight is out of the table")
  PASS([table rowViewAtRow: 40 makeIfNecessary: NO] == nil
    && [table viewAtColumn: 0 row: 40 makeIfNecessary: NO] == nil
    && [table rowForView: hidden] == -1,
    "and the table no longer keeps its views")
  PASS([rowView superview] == table && [view superview] == rowView,
    "a row in sight stays")
  PASS([editingRowView superview] == table
    && [table viewAtColumn: 0 row: 45 makeIfNecessary: NO] == editing,
    "and so does a row out of sight holding the first responder")

  RELEASE(hidden);
  RELEASE(hiddenRowView);

  END_SET("NSTableView viewAtColumn:row:makeIfNecessary:")
  return 0;
}
