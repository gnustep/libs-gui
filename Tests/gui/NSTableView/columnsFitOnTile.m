/* With a column autoresizing style set, the columns end at the clip view's
   edge also when the application changes a column's width after the table
   is in its scroll view, and they end there exactly: a scroll view 451
   device pixels wide at a scale factor of 1.5 is 300.67 points, and half a
   point left unfilled is a whole pixel of seam. */
#include "Testing.h"

#include <Foundation/NSAutoreleasePool.h>
#include <Foundation/NSArray.h>

#include <AppKit/NSApplication.h>
#include <AppKit/NSClipView.h>
#include <AppKit/NSScrollView.h>
#include <AppKit/NSTableColumn.h>
#include <AppKit/NSTableView.h>

int
main(int argc, const char **argv)
{
  NSTableView		*table;
  NSScrollView		*scroll;
  NSTableColumn		*column;
  NSClipView		*clip;
  CGFloat		visible;
  int			i;

  START_SET("NSTableView columns fit on tile")

  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    {
      if ([[localException name] isEqualToString:
	NSInternalInconsistencyException])
	{
	  SKIP("It looks like GNUstep backend is not yet installed")
	}
    }
  NS_ENDHANDLER

  NS_DURING
    {
      table = AUTORELEASE([[NSTableView alloc]
	initWithFrame: NSMakeRect(0, 0, 100, 100)]);
      for (i = 0; i < 3; i++)
	{
	  NSString	*ident = [NSString stringWithFormat: @"%d", i];

	  column = AUTORELEASE([[NSTableColumn alloc] initWithIdentifier: ident]);
	  [column setWidth: 60.0];
	  [column setMinWidth: 10.0];
	  [column setMaxWidth: 1000.0];
	  [table addTableColumn: column];
	}
      [table setColumnAutoresizingStyle:
	NSTableViewLastColumnOnlyAutoresizingStyle];

      scroll = AUTORELEASE([[NSScrollView alloc]
	initWithFrame: NSMakeRect(0, 0, 451.0 / 1.5, 200)]);
      [scroll setDocumentView: table];
      clip = [scroll contentView];
      visible = [table convertRect: [clip bounds] fromView: clip].size.width;

      [[[table tableColumns] objectAtIndex: 2] setWidth: 40.0];
      PASS(fabs(NSMaxX([table rectOfColumn: 2]) - visible) < 0.01,
	"columns narrowed after the table is placed still reach the edge"
	" (%.3f of %.3f)", NSMaxX([table rectOfColumn: 2]), visible);

      [scroll setFrameSize: NSMakeSize(452.0 / 1.5, 200)];
      visible = [table convertRect: [clip bounds] fromView: clip].size.width;
      PASS(fabs(NSMaxX([table rectOfColumn: 2]) - visible) < 0.01,
	"a change of two thirds of a point is followed too (%.3f of %.3f)",
	NSMaxX([table rectOfColumn: 2]), visible);
    }
  NS_HANDLER
    {
      PASS(0, "unexpected exception %s",
	[[localException reason] UTF8String]);
    }
  NS_ENDHANDLER

  END_SET("NSTableView columns fit on tile")

  return 0;
}
