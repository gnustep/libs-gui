/* A table view in a scroll view taller than its rows, as on macOS: it fills
   the clip view, and a click below its last row, with or without Shift,
   Control, Command or Alternate, deselects every row when the table allows
   an empty selection, and leaves the selection when it does not or when
   the delegate refuses to change it.  The click is delivered as real events through GSClick, so this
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

@interface Veto : NSObject
@end

@implementation Veto
- (BOOL) selectionShouldChangeInTableView: (NSTableView *)tv
{
  return NO;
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
  NSUInteger modifiers[5] = {
    0, NSShiftKeyMask, NSControlKeyMask, NSCommandKeyMask, NSAlternateKeyMask
  };
  const char *names[5] = { "no", "Shift", "Control", "Command", "Alternate" };
  int i;
  int multiple;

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

      for (multiple = 0; multiple < 2; multiple++)
        {
          [tv setAllowsMultipleSelection: multiple];
          for (i = 0; i < 5; i++)
            {
              [tv setAllowsEmptySelection: YES];
              [tv selectRowIndexes: multiple
                ? [NSIndexSet indexSetWithIndexesInRange: NSMakeRange(0, 2)]
                : [NSIndexSet indexSetWithIndex: 1]
                byExtendingSelection: NO];
              GSClickWithModifiers(w, tv, belowRows(tv), modifiers[i]);
              PASS([tv numberOfSelectedRows] == 0 && [tv selectedRow] == -1,
                "%s selection: a click below the last row with %s modifier"
                " deselects every row", multiple ? "multiple" : "single",
                names[i]);

              [tv setAllowsEmptySelection: NO];
              [tv selectRowIndexes: [NSIndexSet indexSetWithIndex: 1]
                byExtendingSelection: NO];
              GSClickWithModifiers(w, tv, belowRows(tv), modifiers[i]);
              PASS([tv selectedRow] == 1 && [tv numberOfSelectedRows] == 1,
                "%s selection: with %s modifier and without empty selection"
                " the row stays selected", multiple ? "multiple" : "single",
                names[i]);
            }
        }

      [tv setAllowsEmptySelection: YES];
      [tv selectRowIndexes: [NSIndexSet indexSetWithIndex: 1]
        byExtendingSelection: NO];
      [tv setDelegate: AUTORELEASE([[Veto alloc] init])];
      GSClick(w, tv, belowRows(tv));
      PASS([tv selectedRow] == 1 && [tv numberOfSelectedRows] == 1,
        "the row stays selected when the delegate refuses the change");
      [tv setDelegate: nil];
    }
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException]
      || [[localException name] isEqualToString: @"NSWindowServerCommunicationException"])
      SKIP("No display available")
  NS_ENDHANDLER

  END_SET("NSTableView click below rows")

  return 0;
}
