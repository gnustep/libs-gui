/* Native WebP round trips and registration. Bitmap operations do not need
   a display server. The fixtures were generated with libwebp directly.
   Both canvases are three red pixels wide. In the animation, the second
   frame replaces just the rightmost pixel with blue. */
#include <string.h>

#import "Testing.h"
#import <Foundation/Foundation.h>
#import <AppKit/NSBitmapImageRep.h>
#import <AppKit/NSGraphics.h>

static const unsigned char still[] =
{
  0x52, 0x49, 0x46, 0x46, 0x1c, 0x00, 0x00, 0x00, 0x57, 0x45,
  0x42, 0x50, 0x56, 0x50, 0x38, 0x4c, 0x0f, 0x00, 0x00, 0x00,
  0x2f, 0x02, 0x00, 0x00, 0x00, 0x07, 0x10, 0xfd, 0x8f, 0xfe,
  0x07, 0x22, 0xa2, 0xff, 0x01, 0x00
};

static const unsigned char animation[] =
{
  0x52, 0x49, 0x46, 0x46, 0x84, 0x00, 0x00, 0x00, 0x57, 0x45,
  0x42, 0x50, 0x56, 0x50, 0x38, 0x58, 0x0a, 0x00, 0x00, 0x00,
  0x02, 0x00, 0x00, 0x00, 0x02, 0x00, 0x00, 0x00, 0x00, 0x00,
  0x41, 0x4e, 0x49, 0x4d, 0x06, 0x00, 0x00, 0x00, 0x00, 0x00,
  0x00, 0x00, 0x03, 0x00, 0x41, 0x4e, 0x4d, 0x46, 0x28, 0x00,
  0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x02, 0x00,
  0x00, 0x00, 0x00, 0x00, 0x28, 0x00, 0x00, 0x00, 0x56, 0x50,
  0x38, 0x4c, 0x0f, 0x00, 0x00, 0x00, 0x2f, 0x02, 0x00, 0x00,
  0x00, 0x07, 0x10, 0xfd, 0x8f, 0xfe, 0x07, 0x22, 0xa2, 0xff,
  0x01, 0x00, 0x41, 0x4e, 0x4d, 0x46, 0x28, 0x00, 0x00, 0x00,
  0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
  0x00, 0x00, 0x5a, 0x00, 0x00, 0x00, 0x56, 0x50, 0x38, 0x4c,
  0x0f, 0x00, 0x00, 0x00, 0x2f, 0x00, 0x00, 0x00, 0x00, 0x07,
  0x10, 0xd1, 0xff, 0xfe, 0x07, 0x22, 0xa2, 0xff, 0x01, 0x00
};

static void
checkAnimation(NSArray *frames)
{
  NSBitmapImageRep *first;
  NSBitmapImageRep *second;
  NSUInteger pixel[4];

  PASS([frames count] == 2, "Both frames decode");
  if ([frames count] != 2)
    {
      return;
    }
  first = [frames objectAtIndex: 0];
  second = [frames objectAtIndex: 1];
  PASS([[first valueForProperty: NSImageFrameCount] intValue] == 2
       && [[first valueForProperty: NSImageCurrentFrame] intValue] == 0
       && [[second valueForProperty: NSImageCurrentFrame] intValue] == 1
       && [[second valueForProperty: NSImageLoopCount] intValue] == 3,
       "WebP preserves the loop count and frame indexes");
  PASS([[first valueForProperty: NSImageCurrentFrameDuration] doubleValue]
       == 0.04
       && [[second valueForProperty: NSImageCurrentFrameDuration] doubleValue]
       == 0.09, "Frame durations are in seconds, not cumulative timestamps");
  [first getPixel: pixel atX: 2 y: 0];
  PASS(pixel[0] == 255 && pixel[2] == 0, "First frame retains its own pixels");
  [second getPixel: pixel atX: 0 y: 0];
  PASS(pixel[0] == 255 && pixel[2] == 0, "Unchanged canvas pixels survive");
  [second getPixel: pixel atX: 2 y: 0];
  PASS(pixel[0] == 0 && pixel[2] == 255, "Frame offset is respected");
}

static void
checkEncoding(void)
{
  /* Include transparent RGB, partial alpha and padding at the row end. */
  unsigned char rgba[] = { 13, 21, 55, 0, 220, 100, 50, 127, 0, 0, 0, 0 };
  unsigned char gray = 85;
  unsigned char *plane = rgba;
  NSBitmapImageRep *rep;
  NSBitmapImageRep *copy;
  NSArray *mismatched;
  NSDictionary *options;
  NSData *bytes;
  NSUInteger pixel[4];

  rep = AUTORELEASE([[NSBitmapImageRep alloc]
    initWithBitmapDataPlanes: &plane pixelsWide: 2 pixelsHigh: 1
    bitsPerSample: 8 samplesPerPixel: 4 hasAlpha: YES isPlanar: NO
    colorSpaceName: NSCalibratedRGBColorSpace
    bitmapFormat: NSAlphaNonpremultipliedBitmapFormat
    bytesPerRow: sizeof(rgba) bitsPerPixel: 32]);
  bytes = [rep representationUsingType: GSWebPFileType properties: nil];
  copy = [NSBitmapImageRep imageRepWithData: bytes];
  PASS([copy hasAlpha] && [copy bytesPerRow] == 8
       && memcmp([copy bitmapData], rgba, 8) == 0,
       "Lossless WebP preserves transparent colors and ignores row padding");

  options = [NSDictionary dictionaryWithObject: [NSNumber numberWithFloat: 0.7]
                                         forKey: NSImageCompressionFactor];
  bytes = [rep representationUsingType: GSWebPFileType properties: options];
  copy = [NSBitmapImageRep imageRepWithData: bytes];
  [copy getPixel: pixel atX: 1 y: 0];
  PASS([copy pixelsWide] == 2 && [copy hasAlpha] && pixel[3] == 127,
       "Lossy WebP preserves alpha");
  PASS([bytes length] >= 16
       && memcmp((const char *)[bytes bytes] + 12, "VP8X", 4) == 0,
       "Lossy output with alpha uses the extended WebP container");
  options = [NSDictionary dictionaryWithObject: [NSNumber numberWithInt: 2]
                                         forKey: NSImageCompressionFactor];
  PASS([rep representationUsingType: GSWebPFileType properties: options] == nil,
       "Invalid compression factors are rejected");

  copy = [NSBitmapImageRep imageRepWithData:
    [NSData dataWithBytes: still length: sizeof(still)]];
  mismatched = [NSArray arrayWithObjects: rep, copy, nil];
  PASS([NSBitmapImageRep representationOfImageRepsInArray: mismatched
                                                usingType: GSWebPFileType
                                               properties: nil] == nil,
       "Animation frames must have the same canvas size");

  plane = &gray;
  rep = AUTORELEASE([[NSBitmapImageRep alloc]
    initWithBitmapDataPlanes: &plane pixelsWide: 1 pixelsHigh: 1
    bitsPerSample: 8 samplesPerPixel: 1 hasAlpha: NO isPlanar: NO
    colorSpaceName: NSCalibratedWhiteColorSpace
    bytesPerRow: 1 bitsPerPixel: 8]);
  bytes = [rep representationUsingType: GSWebPFileType properties: nil];
  copy = [NSBitmapImageRep imageRepWithData: bytes];
  [copy getPixel: pixel atX: 0 y: 0];
  PASS([copy samplesPerPixel] == 3 && pixel[0] == gray && pixel[1] == gray
       && pixel[2] == gray, "Grayscale input is converted to RGB");
}

int
main(void)
{
  NSData *data;
  NSBitmapImageRep *rep;
  NSData *encoded;
  NSMutableData *invalid;
  NSArray *frames;
  NSUInteger pixel[4];
  Class fallback;

  START_SET("WebP bitmap images")
  data = [NSData dataWithBytes: still length: sizeof(still)];
  if (![[NSBitmapImageRep imageUnfilteredFileTypes] containsObject: @"webp"])
    {
      PASS(![NSBitmapImageRep canInitWithData: data],
           "A disabled native decoder leaves WebP to other image reps");
      fallback = NSClassFromString(@"GSImageMagickImageRep");
      if ([[fallback imageUnfilteredFileTypes] containsObject: @"webp"])
        {
          PASS([NSImageRep imageRepClassForData: data] == fallback
               && [[fallback imageRepWithData: data] pixelsWide] == 3,
               "ImageMagick decodes WebP when native support is disabled");
        }
    }
  else
    {
      PASS([NSImageRep imageRepClassForData: data] == [NSBitmapImageRep class],
           "The native bitmap decoder claims WebP");
      rep = [NSBitmapImageRep imageRepWithData: data];
      [rep getPixel: pixel atX: 1 y: 0];
      PASS([rep pixelsWide] == 3 && [rep pixelsHigh] == 1 && ![rep hasAlpha]
           && pixel[0] == 255 && pixel[1] == 0 && pixel[2] == 0,
           "A lossless WebP decodes to RGB");
      encoded = [rep representationUsingType: GSWebPFileType properties: nil];
      PASS([[NSBitmapImageRep imageRepsWithData: encoded] count] == 1,
           "A still WebP round-trips as a single bitmap");
      checkEncoding();

      data = [NSData dataWithBytes: animation length: sizeof(animation)];
      rep = [NSBitmapImageRep imageRepWithData: data];
      PASS([[rep valueForProperty: NSImageFrameCount] intValue] == 2
           && [[rep valueForProperty: NSImageCurrentFrame] intValue] == 0,
           "Single-image loading returns the first animation frame");
      frames = [NSBitmapImageRep imageRepsWithData: data];
      checkAnimation(frames);
      encoded = [NSBitmapImageRep
        representationOfImageRepsInArray: frames
                               usingType: GSWebPFileType
                              properties: nil];
      checkAnimation([NSBitmapImageRep imageRepsWithData: encoded]);

      invalid = [NSMutableData dataWithBytes: animation
                                     length: sizeof(animation)];
      memset((unsigned char *)[invalid mutableBytes] + 24, 0xff, 6);
      PASS(![NSBitmapImageRep canInitWithData: invalid],
           "An oversized animation canvas is rejected before allocation");

      data = [NSData dataWithBytes: still length: sizeof(still) - 4];
      PASS(![NSBitmapImageRep canInitWithData: data]
           && [NSBitmapImageRep imageRepWithData: data] == nil,
           "A truncated RIFF payload is rejected");
      data = [NSData dataWithBytes: "RIFF" length: 4];
      PASS(![NSBitmapImageRep canInitWithData: data],
           "A short signature cannot identify WebP");
    }
  END_SET("WebP bitmap images")
  return 0;
}

