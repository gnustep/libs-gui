/* -rowForView: and -columnForView: take a cell view or any view inside
   one, as a control in a cell view sends its action from, and say -1 for
   a view that is not in the table. */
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
  START_SET("NSTableView rowForView:")

  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name]
      isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  NSTableView           *table;
  NSTableColumn         *column;
  NSTableCellView       *prototype;
  Cells                 *cells = AUTORELEASE([Cells new]);
  NSTableCellView       *view;
  NSView                *elsewhere;

  table = AUTORELEASE([[NSTableView alloc]
    initWithFrame: NSMakeRect(0, 0, 200, 100)]);
  column = AUTORELEASE([[NSTableColumn alloc] initWithIdentifier: @"First"]);
  prototype = AUTORELEASE([[NSTableCellView alloc]
    initWithFrame: NSMakeRect(0, 0, 100, 17)]);
  [prototype setIdentifier: @"Cell"];
  [column setValue: [NSArray arrayWithObject: prototype]
            forKey: @"prototypeCellViews"];
  [table addTableColumn: column];
  [table addTableColumn:
    AUTORELEASE([[NSTableColumn alloc] initWithIdentifier: @"Second"])];
  [table setDelegate: (id)cells];
  [table setDataSource: (id)cells];

  view = (NSTableCellView *)[table viewAtColumn: 1 row: 2 makeIfNecessary: YES];
  elsewhere = AUTORELEASE([[NSView alloc] initWithFrame: NSZeroRect]);

  PASS([table rowForView: view] == 2 && [table columnForView: view] == 1,
    "a cell view is in its row and column")
  PASS([table rowForView: [view textField]] == 2
    && [table columnForView: [view textField]] == 1,
    "and so is a view inside it")
  PASS([table rowForView: elsewhere] == -1
    && [table columnForView: elsewhere] == -1,
    "a view not in the table is in none")

  END_SET("NSTableView rowForView:")
  return 0;
}
