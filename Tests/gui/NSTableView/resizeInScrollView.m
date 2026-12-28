#include "Testing.h"

#include <math.h>

#include <Foundation/NSAutoreleasePool.h>
#include <Foundation/NSException.h>
#include <Foundation/NSUserDefaults.h>

#include <AppKit/NSApplication.h>
#include <AppKit/NSClipView.h>
#include <AppKit/NSScroller.h>
#include <AppKit/NSScrollView.h>
#include <AppKit/NSTableColumn.h>
#include <AppKit/NSTableView.h>
#include <AppKit/NSWindow.h>

#define MAX_TILE_DEPTH 50

@interface DepthScrollView : NSScrollView
{
  int depth;
  BOOL recursed;
}
- (BOOL) recursed;
@end

@implementation DepthScrollView
- (BOOL) recursed
{
  return recursed;
}

- (void) tile
{
  if (depth >= MAX_TILE_DEPTH)
    {
      recursed = YES;
    }
  if (recursed)
    {
      return;
    }
  depth++;
  [super tile];
  depth--;
}
@end

@interface RowSource : NSObject
@end

@implementation RowSource
- (NSInteger) numberOfRowsInTableView: (NSTableView *)aTable
{
  return 4;
}

- (id) tableView: (NSTableView *)aTable
objectValueForTableColumn: (NSTableColumn *)aColumn
             row: (NSInteger)aRow
{
  return @"row";
}
@end

static void
setScaleFactor(NSString *factor)
{
  NSUserDefaults *defs = [NSUserDefaults standardUserDefaults];
  NSMutableDictionary *args = [NSMutableDictionary dictionary];

  [args addEntriesFromDictionary:
    [defs volatileDomainForName: NSArgumentDomain]];
  [args setObject: factor forKey: @"GSScaleFactor"];
  [defs removeVolatileDomainForName: NSArgumentDomain];
  [defs setVolatileDomain: args forName: NSArgumentDomain];
}

static BOOL
isShown(NSScroller *scroller)
{
  return [scroller superview] != nil;
}

static void
checkResizes(RowSource *source, NSString *factor, int columns)
{
  static const CGFloat widths[] = {
    300.37, 299.9, 269.090903259, 513.123, 1000.1, 1919.7, 4097.3,
    16385.0007, 32768.002, 32700.3, 65537.003, 65000.7, 801.77, 200.2
  };
  const int count = sizeof(widths) / sizeof(widths[0]);
  NSWindow *win;
  DepthScrollView *scroll;
  NSTableView *table;
  CGFloat pixel;
  BOOL bounded = YES;
  BOOL hidden = YES;
  BOOL fits = YES;
  int i;

  setScaleFactor(factor);
  win = AUTORELEASE([[NSWindow alloc]
    initWithContentRect: NSMakeRect(50, 100, 300, 150)
              styleMask: NSTitledWindowMask | NSResizableWindowMask
                backing: NSBackingStoreBuffered
                  defer: YES]);
  [win setReleasedWhenClosed: NO];
  scroll = AUTORELEASE([[DepthScrollView alloc]
    initWithFrame: NSMakeRect(0, 0, 300, 150)]);
  table = AUTORELEASE([[NSTableView alloc] initWithFrame: NSZeroRect]);

  for (i = 0; i < columns; i++)
    {
      NSString *identifier = [NSString stringWithFormat: @"%d", i];
      NSTableColumn *column = AUTORELEASE([[NSTableColumn alloc]
        initWithIdentifier: identifier]);

      [column setWidth: 50.3];
      [table addTableColumn: column];
    }
  [table setDataSource: (id)source];
  [scroll setHasVerticalScroller: YES];
  [scroll setHasHorizontalScroller: YES];
  [scroll setAutohidesScrollers: YES];
  [scroll setDocumentView: table];
  [scroll setAutoresizingMask: NSViewWidthSizable | NSViewHeightSizable];
  [table sizeLastColumnToFit];
  [[win contentView] addSubview: scroll];

  pixel = [scroll convertRectFromBase: NSMakeRect(0, 0, 1, 1)].size.width;
  PASS(fabs(pixel * [factor doubleValue] - 1.0) < 0.0001,
    "the window uses scale factor %s", [factor UTF8String]);

  for (i = 0; i < count && bounded; i++)
    {
      CGFloat excess;

      if (widths[i] < 2000)
        {
          [win setFrame: NSMakeRect(50, 100, widths[i], 600.5)
                display: NO];
        }
      else
        {
          [scroll setFrameSize: NSMakeSize(widths[i], 600.5)];
        }
      bounded = ![scroll recursed];
      excess = [table frame].size.width
        - [[scroll contentView] bounds].size.width;
      if (isShown([scroll horizontalScroller])
        || isShown([scroll verticalScroller]))
        {
          hidden = NO;
        }
      if (fabs(excess) >= pixel)
        {
          fits = NO;
        }
      if (!bounded || !hidden || !fits)
        {
          NSLog(@"scale %@, width %.9f: table is %.9f too wide",
            factor, widths[i], excess);
        }
    }
  PASS(bounded, "%d column(s) at scale factor %s: resizing does not recurse",
    columns, [factor UTF8String]);
  PASS(bounded && hidden,
    "%d column(s) at scale factor %s: no scroller is shown",
    columns, [factor UTF8String]);
  PASS(bounded && fits,
    "%d column(s) at scale factor %s: the table keeps the clip view's width",
    columns, [factor UTF8String]);
}

static void
checkRealOverflow(NSString *factor)
{
  NSWindow *win;
  NSScrollView *scroll;
  NSView *doc;
  NSSize clip;
  CGFloat pixel;

  setScaleFactor(factor);
  win = AUTORELEASE([[NSWindow alloc]
    initWithContentRect: NSMakeRect(50, 100, 300, 150)
              styleMask: NSTitledWindowMask
                backing: NSBackingStoreBuffered
                  defer: YES]);
  [win setReleasedWhenClosed: NO];
  scroll = AUTORELEASE([[NSScrollView alloc]
    initWithFrame: NSMakeRect(0, 0, 300, 150)]);
  doc = AUTORELEASE([[NSView alloc] initWithFrame: NSMakeRect(0, 0, 10, 10)]);
  [scroll setHasHorizontalScroller: YES];
  [scroll setAutohidesScrollers: YES];
  [scroll setDocumentView: doc];
  [[win contentView] addSubview: scroll];
  [scroll reflectScrolledClipView: [scroll contentView]];

  clip = [[scroll contentView] bounds].size;
  pixel = [scroll convertRectFromBase: NSMakeRect(0, 0, 1, 1)].size.width;
  [doc setFrameSize: NSMakeSize(clip.width + pixel / 2, 10)];
  [scroll reflectScrolledClipView: [scroll contentView]];
  PASS(!isShown([scroll horizontalScroller]),
    "scale factor %s: half a pixel is not overflow",
    [factor UTF8String]);
  [doc setFrameSize: NSMakeSize(clip.width + pixel * 1.5, 10)];
  [scroll reflectScrolledClipView: [scroll contentView]];
  PASS(isShown([scroll horizontalScroller]),
    "scale factor %s: one and a half pixels of overflow show the scroller",
    [factor UTF8String]);
}

int
main(int argc, const char **argv)
{
  START_SET("NSTableView resizing in an autohiding NSScrollView")

  NS_DURING
    {
      [NSApplication sharedApplication];
    }
  NS_HANDLER
    {
      if ([[localException name]
        isEqualToString: NSInternalInconsistencyException])
        {
          SKIP("It looks like GNUstep backend is not yet installed")
        }
      [localException raise];
    }
  NS_ENDHANDLER

  {
    NSArray *factors = [NSArray arrayWithObjects:
      @"1", @"1.1", @"1.25", @"1.5", @"2", @"3", nil];
    RowSource *source = AUTORELEASE([RowSource new]);
    NSUInteger i;

    for (i = 0; i < [factors count]; i++)
      {
        NSString *factor = [factors objectAtIndex: i];

        checkResizes(source, factor, 1);
        checkResizes(source, factor, 3);
        checkRealOverflow(factor);
      }
  }

  END_SET("NSTableView resizing in an autohiding NSScrollView")
  return 0;
}
