/* A table view in a scroll view taller than its rows, as on macOS: it fills
   the clip view, and a click below its last row deselects every row when
   the table allows an empty selection, and leaves the selection when it
   does not.  The click is delivered as real events through GSClick, so this
   needs a window server and keeps the usual START_SET / SKIP guard. */
#import "Testing.h"
#import "../GSRenderTest.h"

#import <Foundation/NSAutoreleasePool.h>
#import <Foundation/NSGeometry.h>

#import <AppKit/NSApplication.h>
#import <AppKit/NSClipView.h>
#import <AppKit/NSScrollView.h>
#import <AppKit/NSTableColumn.h>
#import <AppKit/NSTableView.h>
#import <AppKit/NSWindow.h>

@interface Source : NSObject
@end

@implementation Source
- (NSInteger) numberOfRowsInTableView: (NSTableView *)tv
{
  return 2;
}
- (id) tableView: (NSTableView *)tv
  objectValueForTableColumn: (NSTableColumn *)col
             row: (NSInteger)row
{
  return @"x";
}
@end

/* A point in the table, below its last row, inside what the clip view shows. */
static NSPoint
belowRows(NSTableView *tv)
{
  NSRect last = [tv rectOfRow: [tv numberOfRows] - 1];
  NSRect shown = [tv visibleRect];
  CGFloat y = [tv isFlipped] ? NSMaxY(shown) - 5.0 : NSMinY(shown) + 5.0;

  return NSMakePoint(NSMidX(last), y);
}

int
main(int argc, const char **argv)
{
  Source *ds;
  NSTableView *tv;
  NSTableColumn *col;
  NSScrollView *sv;
  NSWindow *w;

  START_SET("NSTableView click below rows")

  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  NS_DURING
    {
      ds = AUTORELEASE([[Source alloc] init]);
      tv = AUTORELEASE([[NSTableView alloc]
        initWithFrame: NSMakeRect(0, 0, 180, 40)]);
      col = AUTORELEASE([[NSTableColumn alloc] initWithIdentifier: @"c"]);
      [col setWidth: 160.0];
      [tv addTableColumn: col];
      [tv setDataSource: ds];
      [tv setRowHeight: 18.0];
      [tv setHeaderView: nil];
      [tv reloadData];

      w = AUTORELEASE([[NSWindow alloc]
        initWithContentRect: NSMakeRect(0, 0, 200, 240)
                  styleMask: NSTitledWindowMask
                    backing: NSBackingStoreBuffered
                      defer: NO]);
      sv = AUTORELEASE([[NSScrollView alloc]
        initWithFrame: NSMakeRect(0, 100, 200, 140)]);
      [sv setHasVerticalScroller: YES];
      [sv setDocumentView: tv];
      [[w contentView] addSubview: sv];

      PASS(NSHeight([tv frame]) >= NSHeight([[sv contentView] bounds]),
        "a table shorter than its clip view fills it");
      [sv setFrame: NSMakeRect(0, 0, 200, 240)];
      PASS(NSHeight([tv frame]) >= NSHeight([[sv contentView] bounds]),
        "and still does when the scroll view grows");

      [tv selectRowIndexes: [NSIndexSet indexSetWithIndex: 1]
        byExtendingSelection: NO];
      GSClick(w, tv, belowRows(tv));
      PASS([tv numberOfSelectedRows] == 0 && [tv selectedRow] == -1,
        "a click below the last row deselects every row");

      [tv setAllowsEmptySelection: NO];
      [tv selectRowIndexes: [NSIndexSet indexSetWithIndex: 1]
        byExtendingSelection: NO];
      GSClick(w, tv, belowRows(tv));
      PASS([tv selectedRow] == 1 && [tv numberOfSelectedRows] == 1,
        "without empty selection the row stays selected");
    }
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException]
      || [[localException name] isEqualToString: @"NSWindowServerCommunicationException"])
      SKIP("No display available")
  NS_ENDHANDLER

  END_SET("NSTableView click below rows")

  return 0;
}
