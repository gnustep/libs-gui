/* Scalable SVG image representation.
   SPDX-License-Identifier: LGPL-2.0-or-later
*/
#ifndef _GNUstep_H_GSSVGImageRep
#define _GNUstep_H_GSSVGImageRep

#import <AppKit/NSImageRep.h>

/** A static SVG document rendered at the destination resolution.
 * Registered when GNUstep GUI is built with librsvg support.
 */
APPKIT_EXPORT_CLASS
@interface GSSVGImageRep : NSImageRep
{
@private
  NSData *_svgRepresentation;
  void *_svgHandle;
}

+ (instancetype) imageRepWithData: (NSData *)data;
- (instancetype) initWithData: (NSData *)data;
- (NSData *) SVGRepresentation;
- (NSRect) bounds;

@end

#endif
