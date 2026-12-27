#import "ObjectTesting.h"
#import <Foundation/NSAutoreleasePool.h>
#import <AppKit/NSApplication.h>
#import <AppKit/NSBitmapImageRep.h>
#import <AppKit/NSGraphics.h>
#import <AppKit/NSGraphicsContext.h>

int main()
{
  NSAutoreleasePool *arp = [NSAutoreleasePool new];

  START_SET("NSGraphicsContext current context")

  NS_DURING
  {
    [NSApplication sharedApplication];
  }
  NS_HANDLER
  {
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      {
        SKIP("It looks like GNUstep backend is not yet installed")
      }
  }
  NS_ENDHANDLER

  {
    NSBitmapImageRep *rep;
    NSGraphicsContext *saved;
    NSGraphicsContext *ctxt;
    NSUInteger count;

    rep = [[NSBitmapImageRep alloc] initWithBitmapDataPlanes: NULL
                                                  pixelsWide: 8
                                                  pixelsHigh: 8
                                               bitsPerSample: 8
                                             samplesPerPixel: 4
                                                    hasAlpha: YES
                                                    isPlanar: NO
                                              colorSpaceName: NSDeviceRGBColorSpace
                                                 bytesPerRow: 0
                                                bitsPerPixel: 0];
    saved = RETAIN([NSGraphicsContext currentContext]);
    ctxt = RETAIN([NSGraphicsContext graphicsContextWithBitmapImageRep: rep]);
    count = [ctxt retainCount];

    [NSGraphicsContext setCurrentContext: ctxt];
    PASS([ctxt retainCount] == count + 1,
      "+setCurrentContext: retains the new current context");

    [NSGraphicsContext setCurrentContext: ctxt];
    PASS([ctxt retainCount] == count + 1,
      "setting the same context again does not retain it twice");

    [NSGraphicsContext setCurrentContext: saved];
    PASS([ctxt retainCount] == count,
      "replacing the current context releases the old one");

    RELEASE(ctxt);
    RELEASE(saved);
    RELEASE(rep);
  }

  END_SET("NSGraphicsContext current context")

  [arp release];
  return 0;
}
