/* Native WebP support for NSBitmapImageRep.
   Author: Gregory Casamento <greg.casamento@gmail.com>

   This file is part of the GNUstep GUI Library and is distributed under
   the GNU Lesser General Public License, version 2 or later.
*/

#ifndef _NSBitmapImageRep_WebP_H_include
#define _NSBitmapImageRep_WebP_H_include

#import "AppKit/NSBitmapImageRep.h"

@interface NSBitmapImageRep (WebP)

+ (BOOL) _bitmapIsWebP: (NSData *)data;
+ (NSArray *) _imageRepsWithWebPData: (NSData *)data
                           firstOnly: (BOOL)firstOnly;
+ (NSData *) _webPAnimationWithFrames: (NSArray *)frames
                           properties: (NSDictionary *)properties;
- (NSData *) _webPRepresentationWithProperties: (NSDictionary *)properties;

@end

#endif
