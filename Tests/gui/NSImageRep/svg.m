/* SVG loading, archiving and resolution-independent drawing. */
#import "Testing.h"
#import "../GSDrawTest.h"
#import <GNUstepGUI/GSSVGImageRep.h>

static NSData *
xml(NSString *string)
{
  return [string dataUsingEncoding: NSUTF8StringEncoding];
}

int
main(void)
{
  START_SET("SVG image representation")

  Class svg = NSClassFromString(@"GSSVGImageRep");
  NSData *data = xml(@"<?xml version='1.0'?><!-- icon -->"
    @"<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 2 2'>"
    @"<path fill='red' d='M0 0h0.5v1H0z'/>"
    @"<rect y='1' width='2' height='1' fill='blue' opacity='.5'/>"
    @"</svg>");
  NSString *file = [NSTemporaryDirectory() stringByAppendingPathComponent:
    [[[NSProcessInfo processInfo] globallyUniqueString]
      stringByAppendingPathExtension: @"svg"]];
  NSImage *image;
  GSSVGImageRep *rep, *copy;
  NSImage *canvas;
  NSBitmapImageRep *pixels;

  if (svg == Nil)
    SKIP("GNUstep GUI built without librsvg")

  PASS([NSImageRep imageRepClassForData: data] == svg,
    "SVG data is recognized after an XML declaration and comment");
  PASS([NSImageRep imageRepClassForFileType: @"svg"] == svg,
    "the svg extension selects the scalable representation");
  PASS(![svg canInitWithData: xml(@"<svg>")]
    && ![svg canInitWithData: xml(@"<html/>")]
    && [svg imageRepWithData: [NSData data]] == nil,
    "malformed, non-SVG and empty input are rejected");

  [xml(@"<svg xmlns='http://www.w3.org/2000/svg' width='1in' height='36pt'/>")
    writeToFile: file atomically: YES];
  image = AUTORELEASE([[NSImage alloc] initWithContentsOfFile: file]);
  [[NSFileManager defaultManager] removeItemAtPath: file error: NULL];
  PASS([[[image representations] firstObject] isKindOfClass: svg]
    && NSEqualSizes([image size], NSMakeSize(72, 36)),
    "file loading converts physical dimensions to points");

  image = AUTORELEASE([[NSImage alloc] initWithData: data]);
  rep = [[image representations] firstObject];
  PASS([rep isKindOfClass: svg] && NSEqualSizes([image size], NSMakeSize(2, 2))
    && [rep pixelsWide] == NSImageRepMatchesDevice
    && [rep pixelsHigh] == NSImageRepMatchesDevice,
    "NSImage uses the viewBox for a scalable SVG");
  copy = AUTORELEASE([rep copy]);
  [copy setSize: NSMakeSize(5, 5)];
  copy = [NSKeyedUnarchiver unarchiveObjectWithData:
    [NSKeyedArchiver archivedDataWithRootObject: copy]];
  PASS([[copy SVGRepresentation] isEqual: data]
    && NSEqualSizes([copy size], NSMakeSize(5, 5)),
    "copy and keyed archive preserve the document and logical size");
  copy = [NSUnarchiver unarchiveObjectWithData:
    [NSArchiver archivedDataWithRootObject: rep]];
  PASS([[copy SVGRepresentation] isEqual: data],
    "unkeyed archive preserves the document");

  NS_DURING
    {
      [NSApplication sharedApplication];
    }
  NS_HANDLER
    {
      SKIP("GNUstep backend unavailable")
    }
  NS_ENDHANDLER
  if (!GSCanDrawOffscreen())
    SKIP("backend cannot draw offscreen")

  canvas = GSDrawBegin(40, 40);
  [[NSColor whiteColor] set];
  NSRectFill(NSMakeRect(0, 0, 40, 40));
  [image drawInRect: NSMakeRect(0, 0, 40, 40) fromRect: NSZeroRect
          operation: NSCompositeSourceOver fraction: 1];
  pixels = GSDrawEnd(canvas, 40, 40);
  PASS(GSPixelIs(pixels, 6, 8, 255, 0, 0)
    && GSPixelIs(pixels, 13, 8, 255, 255, 255),
    "enlargement resolves detail smaller than one source pixel");
  PASS(GSPixelIs(pixels, 20, 30, 127, 127, 255),
    "half-transparent blue composites correctly in the bottom half");

  canvas = GSDrawBegin(40, 40);
  [[NSColor whiteColor] set];
  NSRectFill(NSMakeRect(0, 0, 40, 40));
  [image drawInRect: NSMakeRect(0, 0, 40, 40)
           fromRect: NSMakeRect(0, 1, 1, 1)
          operation: NSCompositeSourceOver fraction: 1];
  pixels = GSDrawEnd(canvas, 40, 40);
  PASS(GSPixelIs(pixels, 18, 20, 255, 0, 0)
    && GSPixelIs(pixels, 22, 20, 255, 255, 255),
    "a cropped image redraws at its new scale");

  END_SET("SVG image representation")
  return 0;
}
