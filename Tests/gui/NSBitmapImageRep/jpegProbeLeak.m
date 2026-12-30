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

typedef struct
{
  long total;
  long secondHalf;
} jpegProbeHeapGrowth;

/*
 * Heap growth from repeated +_bitmapIsJPEG: on TIFF bytes after a non-probing
 * empty call each iteration.  Pairing with empty NSData cancels autorelease
 * pool noise; the TIFF probe alone is the #1010 path.  Splitting the run
 * separates a one-time glibc arena step (mostly first half) from a linear
 * ~80-byte-per-probe leak when the source manager is not freed.
 */
static jpegProbeHeapGrowth
heapGrowthForJpegProbe (NSData *tiff, int iterations)
{
  NSData            *empty = [NSData data];
  struct mallinfo2   before, mid, after;
  int                i;
  int                half;

  half = iterations / 2;
  for (i = 0; i < 20; i++)
    {
      NSAutoreleasePool *pool = [NSAutoreleasePool new];
      [NSBitmapImageRep _bitmapIsJPEG: empty];
      [NSBitmapImageRep _bitmapIsJPEG: tiff];
      [pool release];
    }
  before = mallinfo2 ();
  for (i = 0; i < half; i++)
    {
      NSAutoreleasePool *pool = [NSAutoreleasePool new];
      [NSBitmapImageRep _bitmapIsJPEG: empty];
      [NSBitmapImageRep _bitmapIsJPEG: tiff];
      [pool release];
    }
  mid = mallinfo2 ();
  for (i = 0; i < half; i++)
    {
      NSAutoreleasePool *pool = [NSAutoreleasePool new];
      [NSBitmapImageRep _bitmapIsJPEG: empty];
      [NSBitmapImageRep _bitmapIsJPEG: tiff];
      [pool release];
    }
  after = mallinfo2 ();

  {
    jpegProbeHeapGrowth result;

    result.total = (long) after.uordblks - (long) before.uordblks;
    result.secondHalf = (long) after.uordblks - (long) mid.uordblks;
    return result;
  }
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
  NSBitmapImageRep  *rep;
  NSData            *tiff;
  jpegProbeHeapGrowth growth;
  const int          iterations = 500;
  /*
   * Leak is ~80 bytes per TIFF probe; allow modest allocator slack per probe.
   * The second half should stay flat once warmup and the first tranche have
   * paid any one-time arena cost; a sustained leak keeps climbing there.
   */
  const long         maxSecondHalfBytes = (long) (iterations / 2) * 40L;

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

  growth = heapGrowthForJpegProbe (tiff, iterations);

  PASS (growth.secondHalf <= maxSecondHalfBytes,
        "+_bitmapIsJPEG: does not leak on non-JPEG TIFF data "
        "(second-half growth %ld bytes over %d TIFF probes, limit %ld; "
        "total %ld bytes)",
        growth.secondHalf, iterations, maxSecondHalfBytes, growth.total);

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