/* Native WebP support for NSBitmapImageRep.
   Author: Gregory Casamento <greg.casamento@gmail.com>

   This file is part of the GNUstep GUI Library and is distributed under
   the GNU Lesser General Public License, version 2 or later.
*/

#import "config.h"

#if HAVE_LIBWEBP

#include <limits.h>
#include <string.h>
#include <webp/decode.h>
#include <webp/demux.h>
#include <webp/encode.h>
#include <webp/mux.h>

#import <Foundation/NSArray.h>
#import <Foundation/NSAutoreleasePool.h>
#import <Foundation/NSData.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSValue.h>
#import "AppKit/NSGraphics.h"
#import "NSBitmapImageRep+WebP.h"
#import "NSBitmapImageRepPrivate.h"

/* libwebp also accepts raw VP8 streams. Only claim WebP containers here.
   Check the RIFF size before handing a possibly truncated file to a codec. */
static BOOL
GSWebPFeatures(NSData *data, WebPBitstreamFeatures *features)
{
  NSUInteger length = [data length];
  const uint8_t *bytes = [data bytes];
  uint32_t size;

  if (length < 20 || memcmp(bytes, "RIFF", 4) != 0
      || memcmp(bytes + 8, "WEBP", 4) != 0)
    {
      return NO;
    }
  size = bytes[4] | (bytes[5] << 8) | (bytes[6] << 16)
    | ((uint32_t)bytes[7] << 24);
  if (size < 12 || size > length - 8
      || WebPGetFeatures(bytes, size + (size_t)8, features) != VP8_STATUS_OK)
    {
      return NO;
    }

  /* VP8X canvas dimensions can be much larger than a single VP8 frame.
     Bound the decoded byte count before the animation decoder allocates. */
  return features->width > 0 && features->height > 0
    && features->width <= INT_MAX / 4 / features->height;
}

@implementation NSBitmapImageRep (WebP)

+ (BOOL) _bitmapIsWebP: (NSData *)data
{
  WebPBitstreamFeatures features;

  return GSWebPFeatures(data, &features);
}

/* A decoder owns its animation canvas only until the next frame. Each
   bitmap needs its own pixels, including for a partially updated canvas. */
+ (NSBitmapImageRep *) _webPBitmapWithPixels: (NSMutableData *)pixels
                                       width: (int)width
                                      height: (int)height
                                     samples: (int)samples
{
  unsigned char *plane = [pixels mutableBytes];
  NSBitmapImageRep *rep;
  NSBitmapFormat format =
    samples == 4 ? NSAlphaNonpremultipliedBitmapFormat : 0;

  rep = [[self alloc] initWithBitmapDataPlanes: &plane
                                    pixelsWide: width
                                    pixelsHigh: height
                                 bitsPerSample: 8
                               samplesPerPixel: samples
                                      hasAlpha: samples == 4
                                      isPlanar: NO
                                colorSpaceName: NSCalibratedRGBColorSpace
                                  bitmapFormat: format
                                   bytesPerRow: width * samples
                                  bitsPerPixel: 8 * samples];
  if (rep != nil)
    {
      rep->_imageData = RETAIN(pixels);
    }
  return AUTORELEASE(rep);
}

+ (NSArray *) _imageRepsWithWebPData: (NSData *)data
                           firstOnly: (BOOL)firstOnly
{
  WebPBitstreamFeatures features;
  WebPData input;
  WebPAnimDecoder *decoder;
  WebPAnimInfo info;
  NSMutableArray *frames;
  int previous = 0;
  size_t frameSize;
  uint32_t count;
  uint32_t index;

  if (!GSWebPFeatures(data, &features))
    {
      return [NSArray array];
    }
  input.bytes = [data bytes];
  input.size = [data length];
  if (!features.has_animation)
    {
      int samples = features.has_alpha ? 4 : 3;
      int stride = samples * features.width;
      size_t size = stride * features.height;
      NSMutableData *pixels = [NSMutableData dataWithLength: size];
      uint8_t *buffer = [pixels mutableBytes];
      NSBitmapImageRep *rep;

      if (features.has_alpha)
        {
          buffer = WebPDecodeRGBAInto(input.bytes, input.size, buffer,
                                      size, stride);
        }
      else
        {
          buffer = WebPDecodeRGBInto(input.bytes, input.size, buffer,
                                     size, stride);
        }
      if (buffer == NULL)
        {
          return [NSArray array];
        }
      rep = [self _webPBitmapWithPixels: pixels
                                  width: features.width
                                 height: features.height
                                samples: samples];
      return rep ? [NSArray arrayWithObject: rep] : [NSArray array];
    }

  decoder = WebPAnimDecoderNew(&input, NULL);
  if (decoder == NULL)
    {
      return [NSArray array];
    }
  frameSize = features.width * features.height * 4;
  if (!WebPAnimDecoderGetInfo(decoder, &info)
      || info.canvas_width != (uint32_t)features.width
      || info.canvas_height != (uint32_t)features.height
      || info.frame_count == 0
      || (!firstOnly && info.frame_count > INT_MAX / frameSize))
    {
      WebPAnimDecoderDelete(decoder);
      return [NSArray array];
    }

  count = firstOnly ? 1 : info.frame_count;
  frames = [NSMutableArray arrayWithCapacity: count];
  for (index = 0; index < count; index++)
    {
      uint8_t *canvas;
      int timestamp;
      NSMutableData *pixels;
      NSBitmapImageRep *rep;

      if (!WebPAnimDecoderGetNext(decoder, &canvas, &timestamp)
          || timestamp < previous)
        {
          break;
        }
      pixels = [NSMutableData dataWithBytes: canvas length: frameSize];
      rep = [self _webPBitmapWithPixels: pixels
                                  width: features.width
                                 height: features.height
                                samples: 4];
      if (rep == nil)
        {
          break;
        }
      [rep setProperty: NSImageFrameCount
             withValue: [NSNumber numberWithUnsignedInt: info.frame_count]];
      [rep setProperty: NSImageCurrentFrame
             withValue: [NSNumber numberWithUnsignedInt: index]];
      [rep setProperty: NSImageCurrentFrameDuration
             withValue: [NSNumber numberWithDouble:
               (timestamp - previous) / 1000.0]];
      [rep setProperty: NSImageLoopCount
             withValue: [NSNumber numberWithUnsignedInt: info.loop_count]];
      [frames addObject: rep];
      previous = timestamp;
    }
  WebPAnimDecoderDelete(decoder);
  return index == count ? frames : [NSArray array];
}

/* Use the bitmap converter for planar, premultiplied and grayscale input.
   The source remains unchanged, including when encoding fails. */
static BOOL
GSWebPEncode(NSBitmapImageRep *rep, NSDictionary *properties,
             WebPMemoryWriter *writer)
{
  NSNumber *factor = [properties objectForKey: NSImageCompressionFactor];
  double quality;
  NSInteger width = [rep pixelsWide];
  NSInteger height = [rep pixelsHigh];
  BOOL alpha = [rep hasAlpha];
  NSInteger depth = [rep bitsPerSample];
  NSInteger components = [rep samplesPerPixel];
  NSInteger pixelBits = [rep bitsPerPixel];
  NSInteger rowBytes = [rep bytesPerRow];
  int samples = alpha ? 4 : 3;
  NSBitmapFormat format = alpha ? NSAlphaNonpremultipliedBitmapFormat : 0;
  int stride;
  const uint8_t *pixels;
  WebPConfig config;
  WebPPicture picture;
  BOOL success;

  if (properties == nil)
    {
      factor = [rep valueForProperty: NSImageCompressionFactor];
    }
  if (factor != nil && ![factor isKindOfClass: [NSNumber class]])
    {
      return NO;
    }
  quality = factor ? [factor doubleValue] : 1.0;
  if (!(quality >= 0.0 && quality <= 1.0)
      || width <= 0 || width > WEBP_MAX_DIMENSION
      || height <= 0 || height > WEBP_MAX_DIMENSION
      || depth <= 0 || depth > 16
      || components <= alpha || components > 4 + alpha
      || pixelBits < depth * ([rep isPlanar] ? 1 : components)
      || pixelBits > (NSIntegerMax - 7) / width
      || rowBytes < (width * pixelBits + 7) / 8
      || rowBytes > NSIntegerMax / height
      || ([rep bitmapFormat] & NSFloatingPointSamplesBitmapFormat))
    {
      return NO;
    }

  /* libwebp accepts row padding. Keep it if the existing layout matches
     so a padded RGB image does not need a full pixel conversion. */
  stride = width * samples;
  if (pixelBits == 8 * samples && rowBytes <= INT_MAX / height)
    {
      stride = rowBytes;
    }
  rep = [rep _convertToFormatBitsPerSample: 8
                           samplesPerPixel: samples
                                  hasAlpha: alpha
                                  isPlanar: NO
                            colorSpaceName: NSCalibratedRGBColorSpace
                              bitmapFormat: format
                               bytesPerRow: stride
                              bitsPerPixel: 8 * samples];
  pixels = [rep bitmapData];
  if (pixels == NULL || !WebPConfigInit(&config) || !WebPPictureInit(&picture))
    {
      return NO;
    }
  config.lossless = quality == 1.0;
  if (config.lossless)
    {
      /* Preserve RGB samples even under completely transparent pixels. */
      config.exact = 1;
    }
  else
    {
      config.quality = 100.0 * quality;
    }
  picture.width = width;
  picture.height = height;
  picture.use_argb = config.lossless;
  picture.writer = WebPMemoryWrite;
  picture.custom_ptr = writer;
  success = alpha ? WebPPictureImportRGBA(&picture, pixels, stride)
                  : WebPPictureImportRGB(&picture, pixels, stride);
  if (success)
    {
      success = WebPEncode(&config, &picture);
    }
  WebPPictureFree(&picture);
  return success;
}

- (NSData *) _webPRepresentationWithProperties: (NSDictionary *)properties
{
  WebPMemoryWriter writer;
  NSData *data = nil;

  WebPMemoryWriterInit(&writer);
  if (GSWebPEncode(self, properties, &writer))
    {
      data = [NSData dataWithBytes: writer.mem length: writer.size];
    }
  WebPMemoryWriterClear(&writer);
  return data;
}

/* Each supplied bitmap is a complete canvas. Replacing it without blending
   preserves transparent pixels and the timing of repeated frames. */
+ (NSData *) _webPAnimationWithFrames: (NSArray *)frames
                           properties: (NSDictionary *)properties
{
  NSBitmapImageRep *first = [frames firstObject];
  NSNumber *loops = [properties objectForKey: NSImageLoopCount];
  WebPMuxAnimParams params = { 0 };
  WebPMux *mux;
  WebPData output;
  NSData *data = nil;
  NSUInteger index;
  NSUInteger count = [frames count];
  int elapsed = 0;

  if (![first isKindOfClass: [NSBitmapImageRep class]])
    {
      return nil;
    }
  if (loops == nil)
    {
      loops = [first valueForProperty: NSImageLoopCount];
    }
  if (loops != nil
      && (![loops isKindOfClass: [NSNumber class]]
          || !([loops doubleValue] >= 0 && [loops doubleValue] <= 65535)
          || [loops doubleValue] != [loops intValue]))
    {
      return nil;
    }
  params.loop_count = [loops intValue];
  mux = WebPMuxNew();
  if (mux == NULL)
    {
      return nil;
    }
  for (index = 0; index < count; index++)
    {
      NSBitmapImageRep *rep = [frames objectAtIndex: index];
      NSNumber *duration;
      double milliseconds;
      WebPMuxFrameInfo frame = { 0 };
      WebPMemoryWriter writer;
      BOOL added = NO;

      if (![rep isKindOfClass: [NSBitmapImageRep class]]
          || [rep pixelsWide] != [first pixelsWide]
          || [rep pixelsHigh] != [first pixelsHigh])
        {
          break;
        }
      duration = [rep valueForProperty: NSImageCurrentFrameDuration];
      if (duration == nil)
        {
          duration = [properties objectForKey: NSImageCurrentFrameDuration];
        }
      if (duration != nil && ![duration isKindOfClass: [NSNumber class]])
        {
          break;
        }
      milliseconds = duration ? [duration doubleValue] * 1000.0 : 100.0;
      /* The frame duration is 24 bits and decoder timestamps are signed. */
      if (!(milliseconds >= 0 && milliseconds <= 0xffffff))
        {
          break;
        }
      frame.duration = (int)(milliseconds + 0.5);
      if (frame.duration > INT_MAX - elapsed)
        {
          break;
        }
      elapsed += frame.duration;
      frame.id = WEBP_CHUNK_ANMF;
      frame.blend_method = WEBP_MUX_NO_BLEND;
      WebPMemoryWriterInit(&writer);
      ENTER_POOL
      if (GSWebPEncode(rep, properties, &writer))
        {
          frame.bitstream.bytes = writer.mem;
          frame.bitstream.size = writer.size;
          added = WebPMuxPushFrame(mux, &frame, 1) == WEBP_MUX_OK;
        }
      LEAVE_POOL
      WebPMemoryWriterClear(&writer);
      if (!added)
        {
          break;
        }
    }

  WebPDataInit(&output);
  if (index == count && WebPMuxSetAnimationParams(mux, &params) == WEBP_MUX_OK
      && WebPMuxAssemble(mux, &output) == WEBP_MUX_OK)
    {
      data = [NSData dataWithBytes: output.bytes length: output.size];
    }
  WebPDataClear(&output);
  WebPMuxDelete(mux);
  return data;
}

@end

#endif
