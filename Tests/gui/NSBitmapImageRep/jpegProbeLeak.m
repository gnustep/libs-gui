#import "ObjectTesting.h"
#import <Foundation/NSData.h>
#import <Foundation/NSAutoreleasePool.h>
#import <AppKit/NSBitmapImageRep.h>
#import <AppKit/NSGraphics.h>

@interface NSBitmapImageRep (jpegProbeLeak)
+ (BOOL) _bitmapIsJPEG: (NSData *)imageData;
@end

#ifdef __GLIBC__
# ifdef __GLIBC_PREREQ
#  if __GLIBC_PREREQ(2, 33)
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
#  endif /* __GLIBC_PREREQ(2, 33) */
# endif /* __GLIBC_PREREQ */
#endif /* __GLIBC__ */

/*
 * Regression for gnustep/libs-gui #1010: +_bitmapIsJPEG: on TIFF data must not
 * leak the libjpeg source manager allocated while probing for JPEG.
 */
int
main ()
{
  START_SET ("NSBitmapImageRep jpegProbeLeak")
#ifdef __GLIBC__
# ifdef __GLIBC_PREREQ
#  if __GLIBC_PREREQ(2, 33)
  NSBitmapImageRep *rep;
  NSData           *tiff;
  long              growth;
  const int         calls = 500;
  /*
   * With the fix, measured growth is near zero after warmup.  Without it,
   * ~80 bytes leak per call (~40 KiB over 500 calls).  Keep the limit well
   * below that leak so reverting the fix fails the test.
   */
  const long        maxGrowthBytes = (long) calls * 50L;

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
#  else
  SKIP ("mallinfo2 heap probe requires glibc 2.33+");
#  endif /* __GLIBC_PREREQ(2, 33) */
# else
  SKIP ("mallinfo2 heap probe requires glibc 2.33+");
# endif /* __GLIBC_PREREQ */
#else
  SKIP ("mallinfo2 heap probe requires glibc (mallinfo2)");
#endif /* __GLIBC__ */
  END_SET ("NSBitmapImageRep jpegProbeLeak")
  return 0;
}