/* The cancel icon must keep its colors even when the drawing color is white.
 * The shared stop-progress template must remain available for tinting.
 */
#import "Testing.h"
#import "../GSDrawTest.h"

int
main(int argc, char **argv)
{
  START_SET("NSSearchFieldCell cancel image")

  NS_DURING
    {
      [NSApplication sharedApplication];
    }
  NS_HANDLER
    {
      SKIP("It looks like GNUstep backend is not yet installed")
    }
  NS_ENDHANDLER

  if (NO == GSCanDrawOffscreen())
    {
      SKIP("the installed backend does not draw offscreen")
    }

  {
    NSSearchFieldCell *cell;
    NSImage *shared;
    NSImage *canvas;
    NSImage *icon;
    NSBitmapImageRep *pixels;
    NSSize size;

    shared = [NSImage imageNamed: @"NSStopProgressTemplate"];
    cell = [[NSSearchFieldCell alloc] initTextCell: @"find"];
    [cell resetCancelButtonCell];
    icon = [[cell cancelButtonCell] image];
    PASS(icon != nil, "the cancel button has an image");
    PASS([shared isTemplate], "the shared stop image remains a template");

    size = [icon size];
    canvas = GSDrawBeginWhite(size.width, size.height);
    [icon drawInRect: NSMakeRect(0, 0, size.width, size.height)
           fromRect: NSZeroRect
          operation: NSCompositeSourceOver
           fraction: 1.0];
    pixels = GSDrawEnd(canvas, size.width, size.height);
    PASS(GSPixelIs(pixels, (int)size.width / 2, (int)size.height / 2,
                   255, 0, 0),
         "the cancel icon stays red when the drawing color is white");
    RELEASE(cell);
  }

  END_SET("NSSearchFieldCell cancel image")
  return 0;
}

