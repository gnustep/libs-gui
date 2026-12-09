#include "Testing.h"

#include <Foundation/NSAutoreleasePool.h>
#include <Foundation/NSArray.h>

#include <AppKit/NSApplication.h>
#include <AppKit/NSClipView.h>
#include <AppKit/NSScrollView.h>
#include <AppKit/NSTableColumn.h>
#include <AppKit/NSTableView.h>

static NSTableView *
tableIn(NSScrollView *scroll, CGFloat a, CGFloat b, CGFloat c)
{
  NSTableView	*table;
  CGFloat	widths[3] = { a, b, c };
  int		i;

  table = AUTORELEASE([[NSTableView alloc]
    initWithFrame: NSMakeRect(0, 0, 100, 100)]);
  for (i = 0; i < 3; i++)
    {
      NSString		*ident = [NSString stringWithFormat: @"%d", i];
      NSTableColumn	*column;

      column = AUTORELEASE([[NSTableColumn alloc] initWithIdentifier: ident]);
      [column setMinWidth: 10.0];
      [column setMaxWidth: 1000.0];
      [column setWidth: widths[i]];
      [table addTableColumn: column];
    }
  [scroll setDocumentView: table];
  return table;
}

static CGFloat
widthOf(NSTableView *table, int i)
{
  return [[[table tableColumns] objectAtIndex: i] width];
}

int
main(int argc, const char **argv)
{
  NSScrollView	*scroll;
  NSTableView	*table;
  NSClipView	*clip;
  CGFloat	visible;

  START_SET("NSTableView sizeToFit")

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
      scroll = AUTORELEASE([[NSScrollView alloc]
	initWithFrame: NSMakeRect(0, 0, 300, 200)]);
      clip = [scroll contentView];

      table = tableIn(scroll, 300.0, 200.0, 100.0);
      visible = [table convertRect: [clip bounds] fromView: clip].size.width;
      [table sizeToFit];
      PASS(fabs(NSMaxX([table rectOfColumn: 2]) - visible) < 0.01,
	"the columns end at the clip view's edge (%.3f of %.3f)",
	NSMaxX([table rectOfColumn: 2]), visible);
      PASS(fabs((300.0 - widthOf(table, 0)) - (200.0 - widthOf(table, 1)))
	< 0.01,
	"narrowing takes the same width from each column (%.3f %.3f %.3f)",
	widthOf(table, 0), widthOf(table, 1), widthOf(table, 2));
      PASS(widthOf(table, 2) == 10.0,
	"a column stops at its minimum width");

      table = tableIn(scroll, 30.0, 20.0, 10.0);
      [[[table tableColumns] objectAtIndex: 1]
	setResizingMask: NSTableColumnUserResizingMask];
      [table sizeToFit];
      PASS(widthOf(table, 1) == 20.0,
	"a column without the autoresizing mask keeps its width");
      PASS(fabs((widthOf(table, 0) - 30.0) - (widthOf(table, 2) - 10.0))
	< 0.01,
	"widening gives the same width to each autoresizing column"
	" (%.3f %.3f %.3f)",
	widthOf(table, 0), widthOf(table, 1), widthOf(table, 2));
      PASS(fabs(NSMaxX([table rectOfColumn: 2]) - visible) < 0.01,
	"the widened columns end at the clip view's edge (%.3f of %.3f)",
	NSMaxX([table rectOfColumn: 2]), visible);
    }
  NS_HANDLER
    {
      PASS(0, "unexpected exception %s",
	[[localException reason] UTF8String]);
    }
  NS_ENDHANDLER

  END_SET("NSTableView sizeToFit")

  return 0;
}
