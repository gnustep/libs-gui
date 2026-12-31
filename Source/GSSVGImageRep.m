/* Scalable SVG image representation.
   SPDX-License-Identifier: LGPL-2.0-or-later
*/
#include "config.h"
#if HAVE_LIBRSVG
#import "GNUstepGUI/GSSVGImageRep.h"
#import "AppKit/NSBitmapImageRep.h"
#import "AppKit/NSGraphics.h"
#import <Foundation/NSAffineTransform.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSCoder.h>
#import <Foundation/NSKeyedArchiver.h>
#import <Foundation/NSData.h>
#include <math.h>
#include <string.h>
#include <librsvg/rsvg.h>

/* Load from memory without a base URL.  An image must not resolve references
 * relative to the application's working directory. */
static RsvgHandle *
loadSVG(NSData *data)
{
  if ([data length] == 0)
    return NULL;
  return rsvg_handle_new_from_data([data bytes], [data length], NULL);
}

@implementation GSSVGImageRep

+ (NSArray *) imageUnfilteredFileTypes
{
  return [NSArray arrayWithObject: @"svg"];
}

+ (NSArray *) imageFileTypes
{
  return [self imageUnfilteredFileTypes];
}

+ (NSArray *) imageUnfilteredPasteboardTypes
{
  return [NSArray arrayWithObjects: @"image/svg+xml", @"public.svg-image", nil];
}

+ (BOOL) canInitWithData: (NSData *)data
{
  const unsigned char *bytes = [data bytes];
  NSUInteger length = [data length];
  RsvgHandle *handle;

  /* Reject binary formats cheaply.  Leave XML declarations, byte order
   * marks, comments and namespace prefixes to the SVG parser. */
  if (length < 6)
    return NO;
  if (bytes[0] != '<' && !g_ascii_isspace(bytes[0])
      && memcmp(bytes, "\xef\xbb\xbf", 3) != 0
      && memcmp(bytes, "\xfe\xff", 2) != 0
      && memcmp(bytes, "\xff\xfe", 2) != 0
      && !(bytes[0] == 0 && bytes[1] == '<'))
    return NO;
  handle = loadSVG(data);
  if (handle == NULL)
    return NO;
  g_object_unref(handle);
  return YES;
}

+ (instancetype) imageRepWithData: (NSData *)data
{
  return AUTORELEASE([[self alloc] initWithData: data]);
}

- (instancetype) initWithData: (NSData *)data
{
  self = [super init];
  if (self != nil)
    {
      double width, height;
      RsvgHandle *handle = loadSVG(data);

      if (handle == NULL)
        {
          RELEASE(self);
          return nil;
        }
      _svgHandle = handle;
      _svgRepresentation = [data copy];
      /* Physical units are in AppKit points.  Unitless SVG lengths map
       * directly to points, as do the dimensions of a bare viewBox. */
      rsvg_handle_set_dpi(handle, 72);
      if (!rsvg_handle_get_intrinsic_size_in_pixels(handle, &width, &height))
        {
          RsvgRectangle box;
          gboolean hasBox;

          rsvg_handle_get_intrinsic_dimensions(handle, NULL, NULL, NULL, NULL,
                                               &hasBox, &box);
          width = hasBox ? box.width : 300;
          height = hasBox ? box.height : 150;
        }
      _size = NSMakeSize(width, height);
      if (!isfinite(_size.width) || !isfinite(_size.height)
          || _size.width <= 0 || _size.height <= 0)
        {
          RELEASE(self);
          return nil;
        }
      _pixelsWide = _pixelsHigh = NSImageRepMatchesDevice;
      _bitsPerSample = 8;
      _hasAlpha = YES;
      [self setColorSpaceName: NSDeviceRGBColorSpace];
    }
  return self;
}

- (void) dealloc
{
  if (_svgHandle != NULL)
    g_object_unref(_svgHandle);
  RELEASE(_svgRepresentation);
  [super dealloc];
}

- (NSData *) SVGRepresentation
{
  return _svgRepresentation;
}

- (NSRect) bounds
{
  return NSMakeRect(0, 0, _size.width, _size.height);
}

- (id) copyWithZone: (NSZone *)zone
{
  id copy = [[[self class] allocWithZone: zone] initWithData: _svgRepresentation];

  [copy setSize: _size];
  return copy;
}

- (void) encodeWithCoder: (NSCoder *)coder
{
  if ([coder allowsKeyedCoding])
    {
      [coder encodeObject: _svgRepresentation forKey: @"GSSVGData"];
      [coder encodeSize: _size forKey: @"GSSVGSize"];
    }
  else
    {
      [coder encodeObject: _svgRepresentation];
      [coder encodeSize: _size];
    }
}

- (id) initWithCoder: (NSCoder *)coder
{
  BOOL keyed = [coder allowsKeyedCoding];
  NSData *data = keyed ? [coder decodeObjectForKey: @"GSSVGData"]
                       : [coder decodeObject];

  self = [self initWithData: data];
  if (self != nil)
    _size = keyed ? [coder decodeSizeForKey: @"GSSVGSize"] : [coder decodeSize];
  return self;
}

/* Use the lengths of the transformed axes, including for rotated images.
 * Bound both the backend cache and the temporary 32-bit surface (64 MiB). */
- (NSSize) _svgRasterSize: (NSSize)size
{
  NSAffineTransformStruct t = [[[NSGraphicsContext currentContext]
                                GSCurrentCTM] transformStruct];
  double w = ceil(size.width * hypot(t.m11, t.m12));
  double h = ceil(size.height * hypot(t.m21, t.m22));

  if (!(w > 0 && h > 0 && w <= 32767 && h <= 32767 && w * h <= 16777216))
    return NSZeroSize;
  return NSMakeSize(w, h);
}

/* The cache contains the entire document even when only a crop is drawn.
 * Resolve that crop at the destination scale. */
- (NSSize) _cacheSizeForDrawing: (NSSize)srcSize toSize: (NSSize)dstSize
{
  return [self _svgRasterSize:
    NSMakeSize(_size.width * dstSize.width / srcSize.width,
               _size.height * dstSize.height / srcSize.height)];
}

- (BOOL) draw
{
  NSSize pixels = [self _svgRasterSize: _size];
  int width = pixels.width;
  int height = pixels.height;
  NSBitmapImageRep *bitmap;
  cairo_surface_t *surface;
  cairo_t *cr;
  RsvgRectangle viewport = { 0, 0, _size.width, _size.height };
  unsigned char *bytes;
  BOOL ok;

  if (width == 0 || _svgHandle == NULL)
    return NO;

  bitmap = [[NSBitmapImageRep alloc]
    initWithBitmapDataPlanes: NULL pixelsWide: width pixelsHigh: height
    bitsPerSample: 8 samplesPerPixel: 4 hasAlpha: YES isPlanar: NO
    colorSpaceName: NSDeviceRGBColorSpace bytesPerRow: width * 4 bitsPerPixel: 32];
  bytes = [bitmap bitmapData];
  if (bytes == NULL)
    {
      RELEASE(bitmap);
      return NO;
    }
  memset(bytes, 0, width * height * 4);
  surface = cairo_image_surface_create_for_data(bytes, CAIRO_FORMAT_ARGB32,
                                                 width, height, width * 4);
  cr = cairo_create(surface);
  cairo_scale(cr, width / _size.width, height / _size.height);
  ok = rsvg_handle_render_document(_svgHandle, cr, &viewport, NULL)
    && cairo_status(cr) == CAIRO_STATUS_SUCCESS;
  cairo_destroy(cr);
  cairo_surface_destroy(surface);
  if (ok)
    {
      int i;

      /* Cairo stores native-endian premultiplied ARGB words.  AppKit
       * expects premultiplied RGBA bytes, regardless of host byte order. */
      for (i = 0; i < width * height; i++, bytes += 4)
        {
          uint32_t pixel;

          memcpy(&pixel, bytes, sizeof(pixel));
          bytes[0] = pixel >> 16;
          bytes[1] = pixel >> 8;
          bytes[2] = pixel;
          bytes[3] = pixel >> 24;
        }
      [bitmap setSize: _size];
      ok = [bitmap draw];
    }
  RELEASE(bitmap);
  return ok;
}
@end
#endif
