#import "ObjectTesting.h"
#import <Foundation/NSData.h>
#import <Foundation/NSAutoreleasePool.h>
#import <AppKit/NSBitmapImageRep.h>
#import <AppKit/NSGraphics.h>

@interface NSBitmapImageRep (jpegProbeLeak)
+ (BOOL) _bitmapIsJPEG: (NSData *)imageData;
@end

#if defined(__GLIBC__) && __GLIBC_PREREQ(2, 33)
#include <malloc.h>

/*
 * Heap growth from repeated +_bitmapIsJPEG: on non-JPEG bytes.  This is the
 * code path that leaked the libjpeg source manager (#1010); TIFF decoding is
 * not involved.  mallinfo2().uordblks is high-water arena usage, so allow
 * modest slack but catch ~72-byte-per-call leaks (500 calls is about 36 KiB).
 */
static long
heapGrowthForJpegProbe (NSData *data, int calls)
{
  struct mallinfo2 before, after;
  int i;

  for (i = 0; i < 20; i++)
    {
      NSAutoreleasePool *pool = [NSAutoreleasePool new];
      [NSBitmapImageRep _bitmapIsJPEG: data];
      [pool release];
    }
  before = mallinfo2 ();
  for (i = 0; i < calls; i++)
    {
      NSAutoreleasePool *pool = [NSAutoreleasePool new];
      [NSBitmapImageRep _bitmapIsJPEG: data];
      [pool release];
    }
  after = mallinfo2 ();
  return (long) after.uordblks - (long) before.uordblks;
}
#endif

/*
 * Regression for gnustep/libs-gui #1010: +_bitmapIsJPEG: on TIFF data must not
 * leak the libjpeg source manager allocated while probing for JPEG.
 */
int
main ()
{
  START_SET ("NSBitmapImageRep jpegProbeLeak")
#if defined(__GLIBC__) && __GLIBC_PREREQ(2, 33)
  NSBitmapImageRep *rep;
  NSData           *tiff;
  long              growth;
  const int         calls = 500;
  /*
   * With the source manager freed on the error path, repeated probes only
   * bump glibc arena high-water (roughly 50 KiB here).  Without the fix an
   * extra ~80 bytes per call leaks (~40 KiB over 500 calls).
   */
  const long        maxGrowthBytes = (long) calls * 140L;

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

  growth = heapGrowthForJpegProbe (tiff, calls);

  PASS (growth <= maxGrowthBytes,
        "+_bitmapIsJPEG: does not leak on non-JPEG TIFF data "
        "(growth %ld bytes over %d calls, limit %ld)",
        growth, calls, maxGrowthBytes);

  DESTROY (rep);
#else
  SKIP ("mallinfo2 heap probe requires glibc 2.33+");
#endif
  END_SET ("NSBitmapImageRep jpegProbeLeak")
  return 0;
}