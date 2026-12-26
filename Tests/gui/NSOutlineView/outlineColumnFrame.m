/* The disclosure triangle belongs in the outline column, even when that
   column is not the first one. */
#include "Testing.h"

#include <Foundation/NSAutoreleasePool.h>
#include <Foundation/NSArray.h>
#include <Foundation/NSString.h>

#include <AppKit/NSApplication.h>
#include <AppKit/NSOutlineView.h>
#include <AppKit/NSTableColumn.h>

@interface OneRoot : NSObject
@end
@implementation OneRoot
- (NSInteger) outlineView: (NSOutlineView *)ov numberOfChildrenOfItem: (id)item
{
  if (item == nil || [item isEqual: @"root"])
    return 1;
  return 0;
}
- (id) outlineView: (NSOutlineView *)ov child: (NSInteger)i ofItem: (id)item
{
  return item == nil ? @"root" : @"child";
}
- (BOOL) outlineView: (NSOutlineView *)ov isItemExpandable: (id)item
{
  return item == nil || [item isEqual: @"root"];
}
- (id) outlineView: (NSOutlineView *)ov
       objectValueForTableColumn: (NSTableColumn *)col
       byItem: (id)item
{
  return item;
}
@end

int main()
{
  NSOutlineView *ov;
  NSTableColumn *first;
  NSTableColumn *outline;
  OneRoot *ds;
  NSRect cell;
  NSRect marker;

  START_SET("NSOutlineView outline column frame")

  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  NS_DURING
    {
      ov = AUTORELEASE([[NSOutlineView alloc]
        initWithFrame: NSMakeRect(0, 0, 400, 200)]);
      first = AUTORELEASE([[NSTableColumn alloc] initWithIdentifier: @"first"]);
      outline = AUTORELEASE([[NSTableColumn alloc] initWithIdentifier: @"outline"]);
      [first setWidth: 150.0];
      [outline setWidth: 200.0];
      [ov addTableColumn: first];
      [ov addTableColumn: outline];
      [ov setOutlineTableColumn: outline];
      ds = AUTORELEASE([OneRoot new]);
      [ov setDataSource: ds];
      [ov reloadData];
      [ov tile];

      cell = [ov frameOfCellAtColumn: 1 row: 0];
      marker = [ov frameOfOutlineCellAtRow: 0];
      PASS(NSMinX(marker) >= NSMinX(cell) && NSMaxX(marker) <= NSMaxX(cell),
           "the disclosure triangle sits inside the outline column");
    }
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException]
      || [[localException name] isEqualToString: @"NSWindowServerCommunicationException"])
      SKIP("No display available")
  NS_ENDHANDLER

  END_SET("NSOutlineView outline column frame")
  return 0;
}
