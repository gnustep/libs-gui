#import "ObjectTesting.h"
#import <Foundation/NSData.h>
#import <Foundation/NSAutoreleasePool.h>
#import <Foundation/NSDictionary.h>
#import <AppKit/NSBitmapImageRep.h>
#import <AppKit/NSGraphics.h>

#if defined(__GLIBC__) && __GLIBC_PREREQ(2, 33)
#include <malloc.h>

/*
 * Compare heap growth from N PNG probes with growth from N TIFF probes in
 * the same process.  mallinfo2().uordblks tracks the allocator's high-water
 * mark, so absolute growth per format is often nonzero in CI even without a
 * leak (arenas are retained).  The #1010 leak only affects TIFF (JPEG probe
 * before TIFF decode), so excess TIFF growth over PNG should stay small once
 * the source manager is freed on the JPEG error path.
 */
static long
tiffHeapExcessOverPng (NSData *tiff, NSData *png, int calls)
{
  struct mallinfo2 before, mid, after;
  int i;

  for (i = 0; i < 20; i++)
    {
      NSAutoreleasePool *pool = [NSAutoreleasePool new];
      [NSBitmapImageRep imageRepsWithData: png];
      [NSBitmapImageRep imageRepsWithData: tiff];
      [pool release];
    }
  before = mallinfo2 ();
  for (i = 0; i < calls; i++)
    {
      NSAutoreleasePool *pool = [NSAutoreleasePool new];
      [NSBitmapImageRep imageRepsWithData: png];
      [pool release];
    }
  mid = mallinfo2 ();
  for (i = 0; i < calls; i++)
    {
      NSAutoreleasePool *pool = [NSAutoreleasePool new];
      [NSBitmapImageRep imageRepsWithData: tiff];
      [pool release];
    }
  after = mallinfo2 ();
  return ((long) after.uordblks - (long) mid.uordblks)
       - ((long) mid.uordblks - (long) before.uordblks);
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
  long              excess;
  const int         calls = 500;
  /* The leaked manager is ~72 bytes per TIFF call; allow some paired noise. */
  const long        maxExcessBytes = (long) calls * 32L;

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

  excess = tiffHeapExcessOverPng (tiff, png, calls);

  PASS (excess <= maxExcessBytes,
        "TIFF +imageRepsWithData: does not leak more than PNG "
        "(excess %ld bytes over %d calls, limit %ld)",
        excess, calls, maxExcessBytes);

  DESTROY (rep);
#else
  SKIP ("mallinfo2 heap probe requires glibc 2.33+");
#endif
  END_SET ("NSBitmapImageRep jpegProbeLeak")
  return 0;
}