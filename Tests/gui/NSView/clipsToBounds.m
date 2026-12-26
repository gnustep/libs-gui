/* A view with -clipsToBounds set to NO can draw outside its frame.  What it
 * draws there has to be kept: the superview redisplays it wherever it
 * redraws, and its own invalidation is not cut off at its bounds.
 *
 * The pixels are read back from the window, so the test needs a display.
 */
#include "Testing.h"
#include <Foundation/Foundation.h>
#include <AppKit/AppKit.h>

#define SPILL 10.0

@interface WhiteView : NSView
@end

@implementation WhiteView
- (void) drawRect: (NSRect)r
{
  [[NSColor whiteColor] set];
  NSRectFill(r);
}
@end

/* Fills its bounds and SPILL points around them. */
@interface SpillView : NSView
{
@public
  NSRect	dirty;
  NSColor	*color;
}
@end

@implementation SpillView
- (void) drawRect: (NSRect)r
{
  dirty = r;
  NSRectClip(r);
  [color set];
  NSRectFill(NSInsetRect([self bounds], -SPILL, -SPILL));
}
@end

static NSWindow		*window;
static WhiteView	*content;

static NSColor *
pixel(CGFloat x, CGFloat y)
{
  NSBitmapImageRep	*rep;
  NSColor		*c;

  [content lockFocus];
  rep = [[NSBitmapImageRep alloc] initWithFocusedViewRect:
    NSMakeRect(x, y, 1, 1)];
  [content unlockFocus];
  c = [[rep colorAtX: 0 y: 0]
    colorUsingColorSpaceName: NSCalibratedRGBColorSpace];
  [rep release];
  return c;
}

static BOOL
isBlue(CGFloat x, CGFloat y)
{
  NSColor	*c = pixel(x, y);

  return [c blueComponent] > 0.9 && [c redComponent] < 0.1;
}

static BOOL
isRed(CGFloat x, CGFloat y)
{
  NSColor	*c = pixel(x, y);

  return [c redComponent] > 0.9 && [c blueComponent] < 0.1;
}

static BOOL
isWhite(CGFloat x, CGFloat y)
{
  NSColor	*c = pixel(x, y);

  return [c redComponent] > 0.9 && [c greenComponent] > 0.9
    && [c blueComponent] > 0.9;
}

static SpillView *
makeView(BOOL clips)
{
  SpillView	*v;

  v = [[[SpillView alloc] initWithFrame: NSMakeRect(100, 80, 60, 40)]
    autorelease];
  [v setClipsToBounds: clips];
  v->color = [NSColor blueColor];
  [content addSubview: v];
  [window display];
  return v;
}

int
main(int argc, char **argv)
{
  NSAutoreleasePool	*pool = [NSAutoreleasePool new];
  SpillView		*v;

  START_SET("NSView clipsToBounds")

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
    }
  NS_ENDHANDLER

  window = [[NSWindow alloc] initWithContentRect: NSMakeRect(50, 50, 300, 200)
				       styleMask: NSBorderlessWindowMask
					 backing: NSBackingStoreBuffered
					   defer: NO];
  content = [[WhiteView alloc] initWithFrame: NSMakeRect(0, 0, 300, 200)];
  [window setContentView: content];
  [window orderFrontRegardless];

  v = makeView(YES);
  PASS([[[[NSView alloc] init] autorelease] clipsToBounds],
    "a view clips to its bounds by default");
  PASS(isBlue(130, 100), "a clipped view draws inside its frame");
  PASS(isWhite(95, 100) && isWhite(130, 125),
    "but not outside of it");
  [v removeFromSuperview];
  [window display];

  v = makeView(NO);
  PASS(isBlue(130, 100), "a view that does not clip draws inside its frame");
  PASS(isBlue(95, 100) && isBlue(130, 125) && isBlue(165, 75),
    "and outside of it");
  PASS(isWhite(85, 100), "only where it draws");
  PASS(NSEqualRects([v visibleRect], NSMakeRect(-100, -80, 300, 200)),
    "its visible rectangle is that of the superview");
  [v display];
  PASS(v->dirty.origin.x < 0 && v->dirty.size.width > 60,
    "-drawRect: may get a rectangle larger than the bounds");
  PASS([content hitTest: NSMakePoint(95, 100)] == content,
    "but it is not hit outside of its frame");

  {
    SpillView	*sv;

    sv = [[[SpillView alloc] initWithFrame: NSMakeRect(-30, 0, 10, 10)]
      autorelease];
    sv->color = [NSColor redColor];
    [v addSubview: sv];
    [window displayIfNeeded];
    PASS(isRed(75, 85), "its subview shows outside of its frame");
    [sv removeFromSuperview];
    [window displayIfNeeded];
    PASS(isWhite(75, 85), "and leaves nothing behind when removed");
  }

  [v setClipsToBounds: YES];
  [window displayIfNeeded];
  PASS(isWhite(95, 100) && isBlue(130, 100),
    "turning clipping on removes what was outside");
  [v setClipsToBounds: NO];
  [window displayIfNeeded];
  PASS(isBlue(95, 100), "and turning it off draws it again");

  [content setNeedsDisplayInRect: NSMakeRect(92, 95, 4, 4)];
  [window displayIfNeeded];
  PASS(isBlue(95, 97),
    "the superview redrawing next to its frame draws it again");

  v->color = [NSColor redColor];
  [v setNeedsDisplay: YES];
  [window displayIfNeeded];
  PASS(isRed(130, 100) && isRed(95, 100) && isRed(165, 75),
    "-setNeedsDisplay: covers what it draws outside its frame");

  v->color = [NSColor blueColor];
  [v setNeedsDisplayInRect: NSMakeRect(-8, 10, 4, 4)];
  [window displayIfNeeded];
  PASS(isBlue(94, 92), "-setNeedsDisplayInRect: is not cut at its bounds");

  [v setFrameOrigin: NSMakePoint(100, 20)];
  [window displayIfNeeded];
  PASS(isWhite(95, 100), "moving it leaves nothing behind");
  PASS(isBlue(95, 40), "and it draws at the new place");

  [v setHidden: YES];
  [window displayIfNeeded];
  PASS(isWhite(95, 40), "hiding it leaves nothing behind");
  [v setHidden: NO];
  [window displayIfNeeded];
  PASS(isBlue(95, 40), "showing it draws it again");

  [v removeFromSuperview];
  [window displayIfNeeded];
  PASS(isWhite(95, 40), "removing it leaves nothing behind");

  {
    NSView	*outer;
    SpillView	*inner;

    /* Window coordinates: outer 100..160 x 80..120, inner 140..180 x 90..110 */
    outer = [[[NSView alloc] initWithFrame: NSMakeRect(100, 80, 60, 40)]
      autorelease];
    inner = [[[SpillView alloc] initWithFrame: NSMakeRect(40, 10, 40, 20)]
      autorelease];
    inner->color = [NSColor blueColor];
    [inner setClipsToBounds: NO];
    [outer addSubview: inner];
    [content addSubview: outer];
    [window display];
    PASS(isBlue(135, 100) && isBlue(150, 115),
      "nested in a clipping view it draws outside its own frame");
    PASS(isWhite(165, 100) && isWhite(150, 125),
      "but not outside of the clipping ancestor");
    [inner setNeedsDisplay: YES];
    [window displayIfNeeded];
    PASS(isWhite(165, 100) && isWhite(150, 125),
      "neither when it is redisplayed on its own");
    [outer removeFromSuperview];
    [window display];
  }

  v = makeView(NO);
  [v setBoundsSize: NSMakeSize(30, 20)];
  [window display];
  PASS(isBlue(85, 100) && isBlue(130, 135) && isWhite(75, 100),
    "a scaled view draws outside its frame in its own scale");
  [v removeFromSuperview];
  [window display];

  {
    NSView	*outer;
    SpillView	*turned;

    outer = [[[NSView alloc] initWithFrame: NSMakeRect(100, 60, 80, 80)]
      autorelease];
    turned = [[[SpillView alloc] initWithFrame: NSMakeRect(40, 20, 20, 20)]
      autorelease];
    turned->color = [NSColor blueColor];
    [turned setClipsToBounds: NO];
    [turned setFrameRotation: 45];
    [outer addSubview: turned];
    [content addSubview: outer];
    [window display];
    /* The center of the turned frame is (140, 94); its corners after the
     * spill reach 28 points left, right, up and down of it. */
    PASS(isBlue(140, 94) && isBlue(118, 94) && isBlue(140, 116),
      "a rotated view draws outside its frame");
    PASS(isWhite(118, 116) && isWhite(162, 72),
      "turned with the view");
    [turned setFrameOrigin: NSMakePoint(75, 20)];
    [window display];
    PASS(isBlue(170, 94), "it draws up to the edge of a clipping ancestor");
    PASS(isWhite(185, 94), "and not outside of it");
    [outer removeFromSuperview];
    [window display];
  }

  [window orderOut: nil];
  END_SET("NSView clipsToBounds")

  [pool release];
  return 0;
}
