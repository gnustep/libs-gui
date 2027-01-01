/* Private support for unpacked asset catalogs. */
#import <Foundation/NSObject.h>

@class NSBundle, NSColor, NSImage, NSString;

@interface GSAssetCatalog : NSObject
+ (NSString *) pathForImageNamed: (NSString *)name
                        inBundle: (NSBundle *)bundle
                           image: (NSImage **)result;
+ (NSColor *) colorNamed: (NSString *)name inBundle: (NSBundle *)bundle;
+ (NSString *) dataPathForName: (NSString *)name inBundle: (NSBundle *)bundle;
@end
