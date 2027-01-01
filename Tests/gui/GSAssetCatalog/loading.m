#include "Testing.h"
#import <Foundation/Foundation.h>
#import <AppKit/NSApplication.h>
#import <AppKit/NSBitmapImageRep.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSDataAsset.h>
#import <AppKit/NSImage.h>
#import <AppKit/NSGraphics.h>

static void
writeFile(NSString *root, NSString *file, NSData *data)
{
  NSString *path = [root stringByAppendingPathComponent: file];

  [[NSFileManager defaultManager]
    createDirectoryAtPath: [path stringByDeletingLastPathComponent]
    withIntermediateDirectories: YES attributes: nil error: NULL];
  PASS([data writeToFile: path atomically: YES], "wrote fixture %s",
       [file UTF8String]);
}

static void
writeText(NSString *root, NSString *file, NSString *text)
{
  writeFile(root, file, [text dataUsingEncoding: NSUTF8StringEncoding]);
}

static NSData *
bitmap(int width)
{
  NSBitmapImageRep *rep = AUTORELEASE([[NSBitmapImageRep alloc]
    initWithBitmapDataPlanes: NULL pixelsWide: width pixelsHigh: width
    bitsPerSample: 8 samplesPerPixel: 3 hasAlpha: NO isPlanar: NO
    colorSpaceName: NSCalibratedRGBColorSpace bytesPerRow: 0 bitsPerPixel: 0]);

  memset([rep bitmapData], 0, width * [rep bytesPerRow]);
  return [rep TIFFRepresentation];
}

int
main(void)
{
  NSString *root, *res, *catalog, *images;
  NSBundle *bundle;
  NSImage *image;
  NSColor *color;
  NSDataAsset *data;

  START_SET("Unpacked asset catalogs")
  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqual: NSInternalInconsistencyException])
      SKIP("GNUstep backend unavailable")
    [localException raise];
  NS_ENDHANDLER

  root = [NSTemporaryDirectory() stringByAppendingPathComponent:
    [[[NSProcessInfo processInfo] globallyUniqueString]
      stringByAppendingPathExtension: @"bundle"]];
  res = [root stringByAppendingPathComponent: @"Resources"];
  catalog = [res stringByAppendingPathComponent: @"Artwork.xcassets"];
  images = @"{\"images\":[{\"scale\":\"2x\",\"filename\":\"large.tiff\"},"
    @"{\"scale\":\"1x\",\"filename\":\"small.tiff\"}],"
    @"\"properties\":{\"template-rendering-intent\":\"template\"}}";
  writeText(catalog, @"Group/Mark.imageset/Contents.json", images);
  writeFile(catalog, @"Group/Mark.imageset/small.tiff", bitmap(8));
  writeFile(catalog, @"Group/Mark.imageset/large.tiff", bitmap(16));
  writeText(catalog, @"Loose.imageset/Contents.json", images);
  writeFile(catalog, @"Loose.imageset/large.tiff", bitmap(16));
  writeFile(res, @"Loose.tiff", bitmap(5));
  writeText(catalog, @"Retina.imageset/Contents.json",
    @"{\"images\":[{\"idiom\":\"iphone\",\"filename\":\"phone.tiff\"},"
    @"{\"idiom\":\"mac\",\"scale\":\"2x\",\"filename\":\"desktop.tiff\"}]}");
  writeFile(catalog, @"Retina.imageset/phone.tiff", bitmap(4));
  writeFile(catalog, @"Retina.imageset/desktop.tiff", bitmap(12));
  writeText(catalog, @"Broken.imageset/Contents.json", @"{");
  writeText(catalog, @"Brand/Contents.json",
    @"{\"properties\":{\"provides-namespace\":true}}");
  writeText(catalog, @"Brand/Ink.colorset/Contents.json",
    @"{\"colors\":[{\"idiom\":\"universal\",\"color\":{\"color-space\":\"srgb\","
    @"\"components\":{\"red\":\"0xFF\",\"green\":0.5,\"blue\":\"0\",\"alpha\":\"0.75\"}}}]}");
  writeText(catalog, @"Shade.colorset/Contents.json",
    @"{\"colors\":[{\"idiom\":\"universal\",\"color\":{\"color-space\":\"gray-gamma-22\","
    @"\"components\":{\"white\":0.25}}},{\"idiom\":\"mac\",\"color\":{"
    @"\"color-space\":\"gray-gamma-22\",\"components\":{\"white\":0.5}}}]}");
  writeText(catalog, @"Invalid.colorset/Contents.json", @"{\"colors\":[null,{}]}");
  writeText(res, @"Other.xcassets/Blob.dataset/Contents.json",
    @"{\"data\":[{\"idiom\":\"universal\",\"filename\":\"payload.json\"}]}");
  writeText(res, @"Other.xcassets/Blob.dataset/payload.json", @"{}");

  bundle = [NSBundle bundleWithPath: root];
  image = [bundle imageForResource: @"Mark"];
  PASS([image isTemplate] && [[image representations] count] == 2,
       "both catalog scales and template intent load");
  PASS([image size].width == 8
       && [[[image representations] lastObject] size].width == 8
       && [[[image representations] lastObject] pixelsWide] == 16,
       "the 2x representation has the correct point size");
  PASS([[bundle pathForImageResource: @"Mark"] hasSuffix: @"small.tiff"],
       "path lookup returns the lowest available scale");
  PASS([[bundle imageForResource: @"Loose"] size].width == 5,
       "ordinary resources take precedence");
  image = [bundle imageForResource: @"Retina"];
  PASS([image size].width == 6 && [[image representations] count] == 1,
       "a desktop 2x-only set has the correct logical size");
  PASS([bundle imageForResource: @"Broken"] == nil,
       "malformed metadata does not produce an image");

  color = [NSColor colorNamed: @"Brand/Ink" bundle: bundle];
  PASS([color redComponent] == 1 && [color greenComponent] == 0.5
       && [color alphaComponent] == 0.75, "namespaced color components load");
  PASS([NSColor colorNamed: @"Ink" bundle: bundle] == nil
       && [NSColor colorNamed: @"Brand/Ink"] == nil,
       "colors stay within their namespace and bundle");
  color = [NSColor colorNamed: @"Shade" bundle: bundle];
  PASS([color whiteComponent] == 0.5 && [color alphaComponent] == 1,
       "desktop grayscale takes precedence over universal grayscale");
  PASS([NSColor colorNamed: @"Invalid" bundle: bundle] == nil,
       "invalid color entries are ignored");
  data = AUTORELEASE([[NSDataAsset alloc] initWithName: @"Blob" bundle: bundle]);
  PASS([[data data] isEqual: [@"{}" dataUsingEncoding: NSUTF8StringEncoding]]
       && [[data typeIdentifier] isEqual: @"public.json"],
       "data loads from a second catalog");
  [[NSFileManager defaultManager] removeItemAtPath: root error: NULL];
  END_SET("Unpacked asset catalogs")
  return 0;
}
