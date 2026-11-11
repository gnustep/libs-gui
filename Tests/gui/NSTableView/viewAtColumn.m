/* -viewAtColumn:row:makeIfNecessary: puts a view it makes in the table, in
   its row's view, as drawing the row does: a view asked for before the
   table is drawn is one that can be shown, edited and found again. */
#import "Testing.h"
#import <Foundation/Foundation.h>
#import <AppKit/AppKit.h>

@interface Cells : NSObject
@end

@implementation Cells
- (NSInteger) numberOfRowsInTableView: (NSTableView *)tableView
{
  return 3;
}

- (NSView *) tableView: (NSTableView *)tableView
    viewForTableColumn: (NSTableColumn *)column
                   row: (NSInteger)row
{
  return AUTORELEASE([[NSTableCellView alloc]
    initWithFrame: NSMakeRect(0, 0, 100, 17)]);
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
  NSTableView           *table;
  NSTableColumn         *column;
  NSTableCellView       *prototype;
  Cells                 *cells = AUTORELEASE([Cells new]);
  NSView                *view;
  NSTableRowView        *rowView;

  window = AUTORELEASE([[NSWindow alloc]
    initWithContentRect: NSMakeRect(0, 0, 200, 100)
              styleMask: NSTitledWindowMask
                backing: NSBackingStoreBuffered
                  defer: YES]);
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
  [[window contentView] addSubview: table];

  view = [table viewAtColumn: 0 row: 1 makeIfNecessary: YES];
  rowView = [table rowViewAtRow: 1 makeIfNecessary: NO];

  PASS(view != nil && rowView != nil && [view superview] == rowView,
    "a view made is in its row's view")
  PASS([rowView superview] == table, "which is in the table")
  PASS([view window] == window, "and so in its window")
  PASS([table viewAtColumn: 0 row: 1 makeIfNecessary: NO] == view,
    "and it is the view found again")

  END_SET("NSTableView viewAtColumn:row:makeIfNecessary:")
  return 0;
}
