#include "Testing.h"

#include <Foundation/NSArray.h>
#include <Foundation/NSAutoreleasePool.h>
#include <Foundation/NSDictionary.h>
#include <Foundation/NSString.h>

#include <AppKit/NSFont.h>

#include <GNUstepGUI/GSFontInfo.h>

@interface OneFontEnumerator : GSFontEnumerator
@end

@implementation OneFontEnumerator
- (void) enumerateFontsAndFamilies
{
  allFontNames = [[NSArray alloc] initWithObjects: @"OnlyFont", nil];
  allFontFamilies = [NSMutableDictionary new];
}
- (NSString *) defaultSystemFontName
{
  return @"OnlyFont";
}
- (NSString *) defaultBoldSystemFontName
{
  return @"OnlyFont";
}
- (NSString *) defaultFixedPitchFontName
{
  return @"OnlyFont";
}
@end

@interface OneFontInfo : GSFontInfo
@end

@implementation OneFontInfo
- (id) initWithFontName: (NSString *)name
                 matrix: (const CGFloat *)fmatrix
             screenFont: (BOOL)screenFont
{
  if ([name isEqualToString: @"OnlyFont"] == NO)
    {
      [self release];
      return nil;
    }
  return [super init];
}
@end

int
main(int argc, char **argv)
{
  NSAutoreleasePool *pool = [NSAutoreleasePool new];

  START_SET("NSFont replacement of a missing font")

  NSFont *font;

  [GSFontEnumerator setDefaultClass: [OneFontEnumerator class]];
  [GSFontInfo setDefaultClass: [OneFontInfo class]];

  font = [NSFont fontWithName: @"Helvetica" size: 24.0];
  PASS(font != nil,
    "a missing Helvetica is replaced when it is the first font requested");
  PASS([NSFont fontWithName: @"Helvetica-Bold" size: 24.0] != nil
    && [NSFont fontWithName: @"Courier" size: 24.0] != nil,
    "a missing Helvetica-Bold and Courier are replaced");
  PASS([NSFont fontWithName: @"NoSuchFont" size: 24.0] == nil,
    "other missing fonts are not replaced");
  PASS([NSFont systemFontOfSize: 12.0] != nil,
    "the system font is found afterwards");

  END_SET("NSFont replacement of a missing font")

  [pool release];
  return 0;
}
