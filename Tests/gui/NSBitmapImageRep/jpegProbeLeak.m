#import "ObjectTesting.h"
#import <Foundation/NSData.h>
#import <Foundation/NSAutoreleasePool.h>
#import <Foundation/NSDictionary.h>
#import <AppKit/NSBitmapImageRep.h>
#import <AppKit/NSGraphics.h>

#if defined(__GLIBC__) && __GLIBC_PREREQ(2, 33)
#include <malloc.h>

static long
heapGrowthForData (NSData *data, int calls)
{
  struct mallinfo2 before, after;
  int i;

  for (i = 0; i < 10; i++)
    {
      NSAutoreleasePool *pool = [NSAutoreleasePool new];
      [NSBitmapImageRep imageRepsWithData: data];
      [pool release];
    }
  before = mallinfo2 ();
  for (i = 0; i < calls; i++)
    {
      NSAutoreleasePool *pool = [NSAutoreleasePool new];
      [NSBitmapImageRep imageRepsWithData: data];
      [pool release];
    }
  after = mallinfo2 ();
  return (long) after.uordblks - (long) before.uordblks;
}
#endif

/*
 * Regression for gnustep/libs-gui #1010: +imageRepsWithData: on TIFF data
 * must not leak the libjpeg source manager allocated while probing for JPEG.
 */
int
main ()
{
  START_SET ("NSBitmapImageRep jpegProbeLeak")
#if defined(__GLIBC__) && __GLIBC_PREREQ(2, 33)
  NSBitmapImageRep *rep;
  NSData           *tiff;
  NSData           *png;
  long              tiffGrowth;
  long              pngGrowth;
  const int         calls = 500;

  rep = [[NSBitmapImageRep alloc] initWithBitmapDataPlanes: NULL
                                                pixelsWide: 4
                                                pixelsHigh: 4
                                             bitsPerSample: 8
                                           samplesPerPixel: 3
                                                  hasAlpha: NO
                                                  isPlanar: NO
                                            colorSpaceName: NSCalibratedRGBColorSpace
                                               bytesPerRow: 0
                                              bitsPerPixel: 0];
  tiff = [rep TIFFRepresentation];
  png = [rep representationUsingType: NSPNGFileType
                          properties: [NSDictionary dictionary]];

  tiffGrowth = heapGrowthForData (tiff, calls);
  pngGrowth = heapGrowthForData (png, calls);

  PASS (pngGrowth < 4096,
        "PNG probe does not leak heap per +imageRepsWithData: call (growth %ld)",
        pngGrowth);
  PASS (tiffGrowth < 4096,
        "TIFF probe does not leak JPEG source manager (growth %ld over %d calls)",
        tiffGrowth, calls);

  DESTROY (rep);
#else
  SKIP ("mallinfo2 heap probe requires glibc 2.33+");
#endif
  END_SET ("NSBitmapImageRep jpegProbeLeak")
  return 0;
}