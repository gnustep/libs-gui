/* Each column autoresizing style sizes the columns of a table that spans
   its clip view when the clip view grows and shrinks, within the columns'
   minimum and maximum widths, passing over hidden columns and columns
   without NSTableColumnAutoresizingMask.  Columns that have not reached
   the clip view's edge are sized only when the view shrinks below their
   end; once they have reached it, counting each visible column's
   intercell spacing as macOS does, or after -sizeToFit, they follow every
   resize.  Setting the style sizes nothing, and
   -setAutoresizesAllColumnsToFit: replaces a table's style with uniform or
   last column only.  Sized columns are whole points except one, and
   end at the clip view's edge.  Columns that overflow the clip view when
   it is placed have not reached its edge: a change of height, or of a
   width still short of their end, sizes nothing, and a width past their
   end fills it.  Once the columns have reached the edge, any change of the
   clip view's frame fills it again.  The none style sizes nothing; a
   table never given a style keeps following with its last column.  The
   style survives a keyed archive under the key NSColumnAutoresizingStyle. */
#include "Testing.h"

#include <Foundation/NSAutoreleasePool.h>
#include <Foundation/NSArray.h>
#include <Foundation/NSDictionary.h>
#include <Foundation/NSKeyedArchiver.h>
#include <Foundation/NSPropertyList.h>

#include <AppKit/NSApplication.h>
#include <AppKit/NSScrollView.h>
#include <AppKit/NSTableColumn.h>
#include <AppKit/NSTableView.h>

static const char *names[] = {
  "none", "uniform", "sequential", "reverse sequential",
  "last column only", "first column only"
};

static CGFloat spacing = 0;
static BOOL setStyle = YES;
static BOOL columnsAfter = NO;

static NSScrollView *
scrollOf(NSTableViewColumnAutoresizingStyle style, CGFloat visible,
  CGFloat a, CGFloat b, CGFloat c)
{
  NSScrollView	*scroll;
  NSTableView	*table;
  CGFloat	widths[3] = { a, b, c };
  int		i;

  scroll = AUTORELEASE([[NSScrollView alloc]
    initWithFrame: NSMakeRect(0, 0, visible, 200)]);
  table = AUTORELEASE([[NSTableView alloc]
    initWithFrame: NSMakeRect(0, 0, 100, 100)]);
  if (columnsAfter)
    [scroll setDocumentView: table];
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
  if (setStyle)
    [table setColumnAutoresizingStyle: style];
  if (spacing > 0)
    [table setIntercellSpacing: NSMakeSize(spacing, 2)];
  if (!columnsAfter)
    [scroll setDocumentView: table];
  return scroll;
}

static NSScrollView *
scrollFor(NSTableViewColumnAutoresizingStyle style)
{
  return scrollOf(style, 180, 60, 60, 60);
}

static NSTableColumn *
columnOf(NSScrollView *scroll, int i)
{
  return [[[scroll documentView] tableColumns] objectAtIndex: i];
}

static BOOL
widthsAre(NSScrollView *scroll, CGFloat a, CGFloat b, CGFloat c)
{
  return fabs([columnOf(scroll, 0) width] - a) < 0.01
    && fabs([columnOf(scroll, 1) width] - b) < 0.01
    && fabs([columnOf(scroll, 2) width] - c) < 0.01;
}

static CGFloat
endOf(NSScrollView *scroll)
{
  return [columnOf(scroll, 0) width] + [columnOf(scroll, 1) width]
    + [columnOf(scroll, 2) width];
}

static CGFloat
visibleOf(NSScrollView *scroll)
{
  return [[scroll contentView] bounds].size.width;
}

static BOOL
fills(NSScrollView *scroll)
{
  int	fractions = 0;
  int	i;

  for (i = 0; i < 3; i++)
    {
      CGFloat	w = [columnOf(scroll, i) width];

      if (fabs(w - floor(w + 0.5)) > 0.001)
	fractions++;
    }
  return fractions <= 1 && fabs(endOf(scroll) - visibleOf(scroll)) < 0.01;
}

#define WIDTHS(s) [columnOf(s, 0) width], [columnOf(s, 1) width], \
  [columnOf(s, 2) width]

int
main(int argc, const char **argv)
{
  CGFloat	grown[6][3] = {
    {0}, {100, 100, 100}, {60, 60, 180}, {180, 60, 60},
    {60, 60, 180}, {180, 60, 60}
  };
  CGFloat	shrunk[6][3] = {
    {0}, {40, 40, 40}, {60, 50, 10}, {10, 50, 60},
    {60, 60, 10}, {10, 60, 60}
  };
  CGFloat	limitsGrown[6][3] = {
    {0}, {80, 150, 70}, {60, 170, 70}, {80, 160, 60},
    {60, 60, 70}, {80, 60, 60}
  };
  CGFloat	limitsShrunk[6][3] = {
    {0}, {50, 10, 40}, {50, 10, 40}, {50, 10, 40},
    {60, 60, 40}, {50, 60, 60}
  };
  NSScrollView	*scroll;
  CGFloat	before;
  int		style;
  int		i;

  START_SET("NSTableView columnAutoresizingStyle")

  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  NS_DURING
    {
      for (style = 0; style <= 5; style++)
	{
	  NSTableView	*table;

	  table = AUTORELEASE([[NSTableView alloc]
	    initWithFrame: NSMakeRect(0, 0, 100, 100)]);
	  [table setColumnAutoresizingStyle: style];
	  PASS([table columnAutoresizingStyle] == style,
	    "%s: the table keeps the style", names[style]);
	}

      for (style = 1; style <= 5; style++)
	{
	  scroll = scrollFor(style);
	  [scroll setFrameSize: NSMakeSize(300, 200)];
	  PASS(widthsAre(scroll, grown[style][0], grown[style][1],
	    grown[style][2]),
	    "%s: the columns follow a wider view (%.2f %.2f %.2f)",
	    names[style], WIDTHS(scroll));
	  [scroll setFrameSize: NSMakeSize(120, 200)];
	  PASS(widthsAre(scroll, shrunk[style][0], shrunk[style][1],
	    shrunk[style][2]),
	    "%s: the columns follow a narrower view (%.2f %.2f %.2f)",
	    names[style], WIDTHS(scroll));
	}

      for (style = 1; style <= 5; style++)
	{
	  scroll = scrollFor(style);
	  [columnOf(scroll, 0) setMinWidth: 50.0];
	  [columnOf(scroll, 0) setMaxWidth: 80.0];
	  [columnOf(scroll, 2) setMinWidth: 40.0];
	  [columnOf(scroll, 2) setMaxWidth: 70.0];
	  [scroll setFrameSize: NSMakeSize(300, 200)];
	  PASS(widthsAre(scroll, limitsGrown[style][0], limitsGrown[style][1],
	    limitsGrown[style][2]),
	    "%s: a column stops at its maximum width (%.2f %.2f %.2f)",
	    names[style], WIDTHS(scroll));
	  [scroll setFrameSize: NSMakeSize(100, 200)];
	  PASS(widthsAre(scroll, limitsShrunk[style][0], limitsShrunk[style][1],
	    limitsShrunk[style][2]),
	    "%s: a column stops at its minimum width (%.2f %.2f %.2f)",
	    names[style], WIDTHS(scroll));
	}

      for (style = 1; style <= 5; style++)
	{
	  scroll = scrollFor(style);
	  [columnOf(scroll, 0) setHidden: YES];
	  [columnOf(scroll, 2) setHidden: YES];
	  before = [columnOf(scroll, 1) width];
	  [scroll setFrameSize: NSMakeSize(300, 200)];
	  PASS(fabs([columnOf(scroll, 1) width] - before - 120.0) < 0.01,
	    "%s: hidden columns take no share (%.2f to %.2f)",
	    names[style], before, [columnOf(scroll, 1) width]);
	}

      for (style = 1; style <= 5; style++)
	{
	  scroll = scrollFor(style);
	  [columnOf(scroll, 0) setResizingMask: NSTableColumnUserResizingMask];
	  [columnOf(scroll, 2) setResizingMask: NSTableColumnUserResizingMask];
	  [scroll setFrameSize: NSMakeSize(300, 200)];
	  PASS(widthsAre(scroll, 60, 180, 60),
	    "%s: columns without the autoresizing mask keep their width"
	    " in a wider view (%.2f %.2f %.2f)", names[style], WIDTHS(scroll));
	  [scroll setFrameSize: NSMakeSize(100, 200)];
	  PASS(widthsAre(scroll, 60, 10, 60),
	    "%s: columns without the autoresizing mask keep their width"
	    " in a narrower view (%.2f %.2f %.2f)", names[style], WIDTHS(scroll));
	}

      for (style = 1; style <= 5; style++)
	{
	  scroll = scrollOf(style, 300, 50, 60, 70);
	  [scroll setFrameSize: NSMakeSize(400, 200)];
	  PASS(widthsAre(scroll, 50, 60, 70),
	    "%s: columns short of the edge keep their width in a wider view"
	    " (%.2f %.2f %.2f)", names[style], WIDTHS(scroll));
	  [scroll setFrameSize: NSMakeSize(250, 200)];
	  PASS(widthsAre(scroll, 50, 60, 70),
	    "%s: columns short of the edge keep their width in a narrower"
	    " view (%.2f %.2f %.2f)", names[style], WIDTHS(scroll));
	  [scroll setFrameSize: NSMakeSize(170, 200)];
	  PASS(fills(scroll),
	    "%s: a view narrower than the columns' end sizes them"
	    " (%.2f %.2f %.2f in %.2f)", names[style], WIDTHS(scroll),
	    visibleOf(scroll));
	  [scroll setFrameSize: NSMakeSize(400, 200)];
	  PASS(fills(scroll),
	    "%s: columns that reached the edge follow a wider view"
	    " (%.2f %.2f %.2f in %.2f)", names[style], WIDTHS(scroll),
	    visibleOf(scroll));
	}

      for (style = 1; style <= 5; style++)
	{
	  scroll = scrollFor(style);
	  [columnOf(scroll, 1) setWidth: 20.0];
	  PASS(widthsAre(scroll, 60, 20, 60),
	    "%s: a column the application narrows leaves a gap"
	    " (%.2f %.2f %.2f)", names[style], WIDTHS(scroll));
	  [scroll setFrameSize: NSMakeSize(200, 200)];
	  PASS(fills(scroll),
	    "%s: the next resize fills the gap (%.2f %.2f %.2f in %.2f)",
	    names[style], WIDTHS(scroll), visibleOf(scroll));
	}

      for (style = 1; style <= 5; style++)
	{
	  NSTableView	*table;

	  spacing = 3;
	  scroll = scrollOf(style, 189, 60, 60, 60);
	  spacing = 0;
	  table = [scroll documentView];
	  [scroll setFrameSize: NSMakeSize(300, 200)];
	  PASS(fabs(NSMaxX([table rectOfColumn: 2]) - visibleOf(scroll)) < 0.01,
	    "%s: columns that reach the edge with their intercell spacing"
	    " follow a wider view (%.2f %.2f %.2f, end %.2f in %.2f)",
	    names[style], WIDTHS(scroll), NSMaxX([table rectOfColumn: 2]),
	    visibleOf(scroll));

	  spacing = 17;
	  scroll = scrollOf(style, 400, 177, 120, 55);
	  spacing = 0;
	  table = [scroll documentView];
	  [scroll setFrameSize: NSMakeSize(402, 200)];
	  PASS(widthsAre(scroll, 177, 120, 55),
	    "%s: columns past the edge with their intercell spacing keep their"
	    " width short of that end (%.2f %.2f %.2f)", names[style],
	    WIDTHS(scroll));
	  [scroll setFrameSize: NSMakeSize(600, 200)];
	  PASS(fabs(NSMaxX([table rectOfColumn: 2]) - visibleOf(scroll)) < 0.01,
	    "%s: and fill a width past it (%.2f %.2f %.2f, end %.2f in %.2f)",
	    names[style], WIDTHS(scroll), NSMaxX([table rectOfColumn: 2]),
	    visibleOf(scroll));

	  spacing = 17;
	  scroll = scrollOf(style, 400, 171, 120, 55);
	  spacing = 0;
	  table = [scroll documentView];
	  [scroll setFrameSize: NSMakeSize(377, 200)];
	  PASS(fabs(NSMaxX([table rectOfColumn: 2]) - visibleOf(scroll)) < 0.01,
	    "%s: columns short of the edge with their intercell spacing fit a"
	    " width below that end (%.2f %.2f %.2f, end %.2f in %.2f)",
	    names[style], WIDTHS(scroll), NSMaxX([table rectOfColumn: 2]),
	    visibleOf(scroll));
	}

      for (style = 1; style <= 5; style++)
	{
	  NSTableView	*table;

	  spacing = 5;
	  columnsAfter = YES;
	  scroll = scrollOf(style, 400, 133, 133, 134);
	  table = [scroll documentView];
	  [scroll setFrameSize: NSMakeSize(350, 200)];
	  PASS(fabs(NSMaxX([table rectOfColumn: 2]) - visibleOf(scroll)) < 0.01,
	    "%s: columns given after placing that overflow a narrower view fit"
	    " it (%.2f %.2f %.2f, end %.2f in %.2f)", names[style],
	    WIDTHS(scroll), NSMaxX([table rectOfColumn: 2]), visibleOf(scroll));

	  scroll = scrollOf(style, 400, 133, 133, 134);
	  table = [scroll documentView];
	  [scroll setFrameSize: NSMakeSize(400, 300)];
	  PASS(fabs(NSMaxX([table rectOfColumn: 2]) - visibleOf(scroll)) < 0.01,
	    "%s: and a taller view (%.2f %.2f %.2f, end %.2f in %.2f)",
	    names[style], WIDTHS(scroll), NSMaxX([table rectOfColumn: 2]),
	    visibleOf(scroll));

	  scroll = scrollOf(style, 400, 200, 150, 150);
	  table = [scroll documentView];
	  [scroll setFrameSize: NSMakeSize(450, 200)];
	  PASS(fabs(NSMaxX([table rectOfColumn: 2]) - visibleOf(scroll)) < 0.01,
	    "%s: and a view widened short of their end (%.2f %.2f %.2f,"
	    " end %.2f in %.2f)", names[style], WIDTHS(scroll),
	    NSMaxX([table rectOfColumn: 2]), visibleOf(scroll));

	  scroll = scrollOf(style, 400, 200, 150, 150);
	  [scroll setFrameSize: NSMakeSize(600, 200)];
	  PASS(widthsAre(scroll, 200, 150, 150),
	    "%s: but keep their widths in a view wider than their end"
	    " (%.2f %.2f %.2f)", names[style], WIDTHS(scroll));

	  scroll = scrollOf(style, 400, 100, 100, 100);
	  table = [scroll documentView];
	  [scroll setFrameSize: NSMakeSize(350, 200)];
	  PASS(widthsAre(scroll, 100, 100, 100),
	    "%s: columns given after placing short of the edge keep their"
	    " widths above their end (%.2f %.2f %.2f)", names[style],
	    WIDTHS(scroll));
	  [scroll setFrameSize: NSMakeSize(250, 200)];
	  PASS(fabs(NSMaxX([table rectOfColumn: 2]) - visibleOf(scroll)) < 0.01,
	    "%s: and fit a view below it (%.2f %.2f %.2f, end %.2f in %.2f)",
	    names[style], WIDTHS(scroll), NSMaxX([table rectOfColumn: 2]),
	    visibleOf(scroll));
	  columnsAfter = NO;

	  scroll = scrollOf(style, 400, 150, 133, 134);
	  table = [scroll documentView];
	  [columnOf(scroll, 2) setWidth: 234];
	  [scroll setFrameSize: NSMakeSize(350, 200)];
	  PASS(widthsAre(scroll, 150, 133, 234),
	    "%s: columns that overflowed when placed and are widened keep"
	    " their widths in a narrower view (%.2f %.2f %.2f)", names[style],
	    WIDTHS(scroll));

	  scroll = scrollOf(style, 400, 150, 133, 134);
	  table = [scroll documentView];
	  [columnOf(scroll, 2) setWidth: 34];
	  [scroll setFrameSize: NSMakeSize(350, 200)];
	  PASS(fabs(NSMaxX([table rectOfColumn: 2]) - visibleOf(scroll)) < 0.01,
	    "%s: and narrowed below a view fill it (%.2f %.2f %.2f, end %.2f"
	    " in %.2f)", names[style], WIDTHS(scroll),
	    NSMaxX([table rectOfColumn: 2]), visibleOf(scroll));
	  spacing = 0;
	}

      for (style = 1; style <= 5; style++)
	{
	  CGFloat	sizes[4][2] = {
	    {150, 400.25}, {150, 400.5}, {100, 401}, {100, 399.25}
	  };
	  BOOL		sized[4] = { NO, YES, NO, YES };

	  spacing = 5;
	  for (i = 0; i < 2; i++)
	    {
	      scroll = scrollOf(style, 400, 150, 150, 150);
	      if (i == 0)
		{
		  [columnOf(scroll, 0) setWidth: 128];
		  [columnOf(scroll, 1) setWidth: 128];
		  [columnOf(scroll, 2) setWidth: 129];
		}
	      else
		{
		  NSTableView	*table = [scroll documentView];
		  CGFloat	widths[3] = { 128, 128, 129 };
		  int		j;

		  while ([[table tableColumns] count] > 0)
		    [table removeTableColumn: [[table tableColumns] lastObject]];
		  for (j = 0; j < 3; j++)
		    {
		      NSString		*ident;
		      NSTableColumn	*column;

		      ident = [NSString stringWithFormat: @"%d", j];
		      column = AUTORELEASE([[NSTableColumn alloc]
			initWithIdentifier: ident]);
		      [column setMinWidth: 10.0];
		      [column setMaxWidth: 1000.0];
		      [column setWidth: widths[j]];
		      [table addTableColumn: column];
		    }
		}
	      [scroll setFrameSize: NSMakeSize(350, 200)];
	      PASS(widthsAre(scroll, 128, 128, 129),
		"%s: columns that overflowed when placed and are then %s to end"
		" at the edge keep their widths in a narrower view"
		" (%.2f %.2f %.2f)", names[style], i == 0 ? "sized" : "replaced",
		WIDTHS(scroll));
	    }

	  for (i = 0; i < 2; i++)
	    {
	      scroll = scrollOf(style, 400, 100 + 50 * i, 100 + 50 * i,
		100 + 50 * i);
	      [columnOf(scroll, 0) setWidth: 128];
	      [columnOf(scroll, 1) setWidth: 128];
	      [columnOf(scroll, 2) setWidth: 129];
	      [scroll setFrameSize: NSMakeSize(400, 300)];
	      PASS(widthsAre(scroll, 128, 128, 129),
		"%s: columns %s when placed and then sized to end at the edge"
		" keep their widths in a taller view (%.2f %.2f %.2f)",
		names[style], i == 0 ? "short of the edge" : "overflowing",
		WIDTHS(scroll));
	    }

	  for (i = 0; i < 4; i++)
	    {
	      CGFloat	w = sizes[i][0];

	      scroll = scrollOf(style, 400, w, w, w);
	      [columnOf(scroll, 0) setWidth: 128];
	      [columnOf(scroll, 1) setWidth: 128];
	      [columnOf(scroll, 2) setWidth: 129];
	      [scroll setFrameSize: NSMakeSize(sizes[i][1], 200)];
	      PASS(widthsAre(scroll, 128, 128, 129) != sized[i],
		"%s: columns %s when placed and ending at 400 are %s in %.2f"
		" (%.2f %.2f %.2f)", names[style],
		w > 128 ? "overflowing" : "short of the edge",
		sized[i] ? "sized" : "kept", sizes[i][1], WIDTHS(scroll));
	    }
	  spacing = 0;
	}

      for (style = 1; style <= 5; style++)
	{
	  scroll = scrollOf(style % 5 + 1, 300, 50, 60, 70);
	  [[scroll documentView] setColumnAutoresizingStyle: style];
	  PASS(widthsAre(scroll, 50, 60, 70),
	    "%s: setting the style sizes nothing (%.2f %.2f %.2f)",
	    names[style], WIDTHS(scroll));
	}

      for (style = 1; style <= 5; style++)
	{
	  scroll = scrollFor(style);
	  [scroll setFrameSize: NSMakeSize(280, 200)];
	  PASS(fills(scroll),
	    "%s: a width change that does not divide evenly gives whole"
	    " points (%.2f %.2f %.2f in %.2f)", names[style], WIDTHS(scroll),
	    visibleOf(scroll));
	  [scroll setFrameSize: NSMakeSize(300.5, 200)];
	  PASS(fills(scroll),
	    "%s: a fractional view width leaves no gap"
	    " (%.2f %.2f %.2f in %.2f)", names[style], WIDTHS(scroll),
	    visibleOf(scroll));
	  [scroll setFrameSize: NSMakeSize(150.5, 200)];
	  PASS(fills(scroll),
	    "%s: nor does a narrower fractional width"
	    " (%.2f %.2f %.2f in %.2f)", names[style], WIDTHS(scroll),
	    visibleOf(scroll));
	}

      for (style = 1; style <= 5; style++)
	{
	  NSTableView	*table;

	  scroll = scrollOf(style, 400, 133, 133, 134);
	  table = [scroll documentView];
	  [table setAutoresizesAllColumnsToFit: YES];
	  PASS([table columnAutoresizingStyle]
	    == NSTableViewUniformColumnAutoresizingStyle
	    && [table autoresizesAllColumnsToFit] == YES,
	    "%s: -setAutoresizesAllColumnsToFit: YES selects uniform",
	    names[style]);
	  [scroll setFrameSize: NSMakeSize(700, 200)];
	  PASS(widthsAre(scroll, 233, 233, 234),
	    "%s: then all columns follow a wider view (%.2f %.2f %.2f)",
	    names[style], WIDTHS(scroll));

	  scroll = scrollOf(style, 400, 133, 133, 134);
	  table = [scroll documentView];
	  PASS([table autoresizesAllColumnsToFit] == (style <= 3),
	    "%s: the table resizes all columns with uniform and the"
	    " sequential styles", names[style]);
	  [table setAutoresizesAllColumnsToFit: NO];
	  PASS([table columnAutoresizingStyle]
	    == NSTableViewLastColumnOnlyAutoresizingStyle
	    && [table autoresizesAllColumnsToFit] == NO,
	    "%s: -setAutoresizesAllColumnsToFit: NO selects last column only",
	    names[style]);
	  [scroll setFrameSize: NSMakeSize(700, 200)];
	  PASS(widthsAre(scroll, 133, 133, 434),
	    "%s: then the last column follows a wider view (%.2f %.2f %.2f)",
	    names[style], WIDTHS(scroll));
	}

      scroll = scrollOf(NSTableViewUniformColumnAutoresizingStyle,
	400, 70, 50, 40);
      [[scroll documentView] sizeToFit];
      PASS(widthsAre(scroll, 150, 130, 120),
	"uniform: -sizeToFit fills the view (%.2f %.2f %.2f)", WIDTHS(scroll));
      [scroll setFrameSize: NSMakeSize(700, 200)];
      PASS(widthsAre(scroll, 250, 230, 220),
	"uniform: the columns -sizeToFit filled follow a wider view"
	" (%.2f %.2f %.2f)", WIDTHS(scroll));

      for (style = 1; style <= 5; style++)
	{
	  scroll = scrollOf(style, 400, 200, 200, 200);
	  PASS(widthsAre(scroll, 200, 200, 200),
	    "%s: placing overflowing columns sizes nothing (%.2f %.2f %.2f)",
	    names[style], WIDTHS(scroll));
	  [scroll setFrameSize: NSMakeSize(400, 300)];
	  PASS(widthsAre(scroll, 200, 200, 200),
	    "%s: nor does a taller view (%.2f %.2f %.2f)",
	    names[style], WIDTHS(scroll));
	  [scroll setFrameSize: NSMakeSize(300, 300)];
	  [scroll setFrameSize: NSMakeSize(350, 300)];
	  PASS(widthsAre(scroll, 200, 200, 200),
	    "%s: nor a width short of their end (%.2f %.2f %.2f)",
	    names[style], WIDTHS(scroll));
	  [scroll setFrameSize: NSMakeSize(700, 300)];
	  PASS(fills(scroll),
	    "%s: a width past their end fills it (%.2f %.2f %.2f in %.2f)",
	    names[style], WIDTHS(scroll), visibleOf(scroll));

	  scroll = scrollOf(style, 400, 133, 133, 134);
	  [columnOf(scroll, 0) setWidth: 33.0];
	  [scroll setFrameSize: NSMakeSize(400, 260)];
	  PASS(fills(scroll),
	    "%s: a taller view fills a gap left after reaching the edge"
	    " (%.2f %.2f %.2f in %.2f)", names[style], WIDTHS(scroll),
	    visibleOf(scroll));

	  scroll = scrollOf(style, 400, 133, 133, 134);
	  [columnOf(scroll, 0) setWidth: 233.0];
	  [scroll setFrameSize: NSMakeSize(400, 260)];
	  PASS(fills(scroll),
	    "%s: and fits an overflow left after reaching it"
	    " (%.2f %.2f %.2f in %.2f)", names[style], WIDTHS(scroll),
	    visibleOf(scroll));

	  scroll = scrollOf(style, 400, 133, 133, 134.25);
	  [scroll setFrameSize: NSMakeSize(380, 200)];
	  PASS(fabs(endOf(scroll) - visibleOf(scroll)) < 0.5,
	    "%s: columns a quarter point past the edge have reached it"
	    " (%.2f %.2f %.2f in %.2f)", names[style], WIDTHS(scroll),
	    visibleOf(scroll));
	  scroll = scrollOf(style, 400, 133, 133, 134.5);
	  [scroll setFrameSize: NSMakeSize(380, 200)];
	  PASS(widthsAre(scroll, 133, 133, 134.5),
	    "%s: columns half a point past it have not (%.2f %.2f %.2f)",
	    names[style], WIDTHS(scroll));
	}

      scroll = scrollOf(NSTableViewNoColumnAutoresizing, 400, 70, 50, 40);
      [scroll setFrameSize: NSMakeSize(600, 200)];
      [scroll setFrameSize: NSMakeSize(150, 200)];
      PASS(widthsAre(scroll, 70, 50, 40),
	"none: no width sizes the columns (%.2f %.2f %.2f)", WIDTHS(scroll));
      [[scroll documentView] setAutoresizesAllColumnsToFit: YES];
      PASS([[scroll documentView] columnAutoresizingStyle]
	== NSTableViewUniformColumnAutoresizingStyle,
	"none: -setAutoresizesAllColumnsToFit: YES selects uniform");

      setStyle = NO;
      scroll = scrollOf(NSTableViewNoColumnAutoresizing, 400, 200, 100, 100);
      setStyle = YES;
      [scroll setFrameSize: NSMakeSize(600, 200)];
      PASS(widthsAre(scroll, 200, 100, 300),
	"a table never given a style follows with its last column"
	" (%.2f %.2f %.2f)", WIDTHS(scroll));

      for (i = 0; i < 2; i++)
	{
	  NSTableView	*table;
	  NSScrollView	*placed;

	  setStyle = (i == 0);
	  scroll = scrollOf(NSTableViewNoColumnAutoresizing, 400, 200, 100, 100);
	  setStyle = YES;
	  table = [NSKeyedUnarchiver unarchiveObjectWithData:
	    [NSKeyedArchiver archivedDataWithRootObject: [scroll documentView]]];
	  placed = AUTORELEASE([[NSScrollView alloc]
	    initWithFrame: NSMakeRect(0, 0, 400, 200)]);
	  [placed setDocumentView: table];
	  [placed setFrameSize: NSMakeSize(600, 200)];
	  PASS(widthsAre(placed, 200, 100, i == 0 ? 100 : 300),
	    "%s (%.2f %.2f %.2f)", i == 0
	    ? "none: an archived table sizes nothing"
	    : "an archived table never given a style follows with its last"
	    " column", WIDTHS(placed));
	}

      for (style = 0; style <= 5; style++)
	{
	  NSTableView	*table;
	  NSTableView	*decoded;
	  NSData	*data;
	  NSArray	*objects;
	  id		stored = nil;

	  table = AUTORELEASE([[NSTableView alloc]
	    initWithFrame: NSMakeRect(0, 0, 100, 100)]);
	  [table setColumnAutoresizingStyle: style];
	  data = [NSKeyedArchiver archivedDataWithRootObject: table];
	  decoded = [NSKeyedUnarchiver unarchiveObjectWithData: data];
	  PASS([decoded columnAutoresizingStyle] == style,
	    "%s: the style survives a keyed archive", names[style]);

	  objects = [[NSPropertyListSerialization
	    propertyListWithData: data
			 options: NSPropertyListImmutable
			  format: NULL
			   error: NULL] objectForKey: @"$objects"];
	  for (i = 0; i < [objects count]; i++)
	    {
	      id	object = [objects objectAtIndex: i];

	      if ([object isKindOfClass: [NSDictionary class]]
		&& [object objectForKey: @"NSTableColumns"] != nil)
		{
		  stored = [object objectForKey: @"NSColumnAutoresizingStyle"];
		}
	    }
	  PASS(stored != nil && [stored intValue] == style,
	    "%s: the archive keeps it as NSColumnAutoresizingStyle",
	    names[style]);
	}
    }
  NS_HANDLER
    {
      PASS(0, "unexpected exception %s",
	[[localException reason] UTF8String]);
    }
  NS_ENDHANDLER

  END_SET("NSTableView columnAutoresizingStyle")

  return 0;
}
