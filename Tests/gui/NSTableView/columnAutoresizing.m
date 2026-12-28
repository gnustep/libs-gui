/* Each column autoresizing style sizes the columns of a table that spans
   its clip view when the clip view grows and shrinks, within the columns'
   minimum and maximum widths, passing over hidden columns and columns
   without NSTableColumnAutoresizingMask; the style survives a keyed
   archive under the key NSColumnAutoresizingStyle. */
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

static NSScrollView *
scrollFor(NSTableViewColumnAutoresizingStyle style)
{
  NSScrollView	*scroll;
  NSTableView	*table;
  int		i;

  scroll = AUTORELEASE([[NSScrollView alloc]
    initWithFrame: NSMakeRect(0, 0, 180, 200)]);
  table = AUTORELEASE([[NSTableView alloc]
    initWithFrame: NSMakeRect(0, 0, 100, 100)]);
  for (i = 0; i < 3; i++)
    {
      NSString		*ident = [NSString stringWithFormat: @"%d", i];
      NSTableColumn	*column;

      column = AUTORELEASE([[NSTableColumn alloc] initWithIdentifier: ident]);
      [column setMinWidth: 10.0];
      [column setMaxWidth: 1000.0];
      [column setWidth: 60.0];
      [table addTableColumn: column];
    }
  [table setColumnAutoresizingStyle: style];
  [scroll setDocumentView: table];
  return scroll;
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
