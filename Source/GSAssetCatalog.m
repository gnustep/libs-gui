/* Read unpacked Xcode asset catalogs in bundle resources. */

#import <Foundation/Foundation.h>
#import "AppKit/NSImage.h"
#import "AppKit/NSImageRep.h"
#import "AppKit/NSColor.h"
#import "GSAssetCatalog.h"
#import "GNUstepGUI/GSTheme.h"
#include <math.h>

static NSDictionary *
dictionary(id value)
{
  return [value isKindOfClass: [NSDictionary class]] ? value : nil;
}

static NSDictionary *
contents(NSString *directory)
{
  NSString *path = [directory stringByAppendingPathComponent: @"Contents.json"];
  NSData *data = [NSData dataWithContentsOfFile: path];

  if (data == nil)
    return nil;
  return dictionary([NSJSONSerialization JSONObjectWithData: data
                                                    options: 0 error: NULL]);
}

/* Ordinary folders group assets without affecting their names. */
static void
indexFolder(NSMutableDictionary *index, NSString *folder, NSString *prefix)
{
  NSFileManager *fm = [NSFileManager defaultManager];
  NSArray *files = [fm contentsOfDirectoryAtPath: folder error: NULL];
  NSString *file;

  for (file in [files sortedArrayUsingSelector: @selector(compare:)])
    {
      NSString *path = [folder stringByAppendingPathComponent: file];
      NSString *ext = [file pathExtension];
      NSDictionary *attrs = [fm attributesOfItemAtPath: path error: NULL];

      if ([file hasPrefix: @"."] || ![[attrs fileType] isEqual: NSFileTypeDirectory])
        continue;
      if ([ext isEqual: @"imageset"] || [ext isEqual: @"colorset"]
          || [ext isEqual: @"dataset"])
        {
          NSString *key = [prefix stringByAppendingString: file];

          if ([index objectForKey: key] == nil)
            [index setObject: path forKey: key];
        }
      else if ([ext length] == 0)
        {
          NSDictionary *props = dictionary([contents(path) objectForKey: @"properties"]);
          id namespaced = [props objectForKey: @"provides-namespace"];
          NSString *group = prefix;

          if ([namespaced isKindOfClass: [NSNumber class]] && [namespaced boolValue])
            group = [prefix stringByAppendingFormat: @"%@/", file];
          indexFolder(index, path, group);
        }
    }
}

/* Index each bundle once, including bundles with no catalogs. Parse set
 * metadata only when requested. Never decode images under the index lock. */
static NSDictionary *
asset(NSBundle *bundle, NSString *name, NSString *extension, NSString **folder)
{
  static NSMutableDictionary *indexes;
  static NSMutableDictionary *metadata;
  NSString *root = [bundle bundlePath];
  NSString *key;
  NSDictionary *index;
  NSDictionary *set;

  if (root == nil || [name length] == 0)
    return nil;
  key = [name stringByAppendingPathExtension: extension];
  @synchronized ([GSAssetCatalog class])
    {
      if (indexes == nil)
        {
          indexes = [NSMutableDictionary new];
          metadata = [NSMutableDictionary new];
        }
      index = [indexes objectForKey: root];
      if (index == nil)
        {
          NSArray *paths = [bundle pathsForResourcesOfType: @"xcassets"
                                              inDirectory: nil];
          NSMutableDictionary *entries = [NSMutableDictionary dictionary];
          NSString *path;

          for (path in paths)
            indexFolder(entries, path, @"");
          [indexes setObject: entries forKey: root];
          index = entries;
        }
      *folder = [index objectForKey: key];
      if (*folder == nil)
        return nil;
      set = [metadata objectForKey: *folder];
      if (set == nil)
        {
          set = contents(*folder);
          if (set != nil)
            [metadata setObject: set forKey: *folder];
        }
    }
  return set;
}

/* Prefer desktop slots to universal defaults. Ignore appearance-specific
 * slots until the drawing appearance can be resolved dynamically. */
static NSArray *
variants(id entries)
{
  NSMutableArray *mac;
  NSMutableArray *universal;
  NSDictionary *entry;

  if (![entries isKindOfClass: [NSArray class]])
    return nil;
  mac = [NSMutableArray array];
  universal = [NSMutableArray array];
  for (entry in entries)
    {
      id idiom;

      if (dictionary(entry) == nil || [entry objectForKey: @"appearances"])
        continue;
      idiom = [entry objectForKey: @"idiom"];
      if ([idiom isEqual: @"mac"])
        [mac addObject: entry];
      else if (idiom == nil || [idiom isEqual: @"universal"])
        [universal addObject: entry];
    }
  [mac addObjectsFromArray: universal];
  return mac;
}

static NSString *
payloadPath(NSString *folder, NSDictionary *entry)
{
  id file = [entry objectForKey: @"filename"];
  NSString *path;

  if (![file isKindOfClass: [NSString class]] || ![file length]
      || ![file isEqual: [file lastPathComponent]]
      || [file isEqual: @"."] || [file isEqual: @".."])
    return nil;
  path = [folder stringByAppendingPathComponent: file];
  if (![[NSFileManager defaultManager] isReadableFileAtPath: path])
    return nil;
  return path;
}

static BOOL
component(id value, CGFloat *result)
{
  double number;

  if ([value isKindOfClass: [NSNumber class]])
    number = [value doubleValue];
  else if ([value isKindOfClass: [NSString class]])
    {
      NSScanner *scanner = [NSScanner scannerWithString: value];

      if ([value hasPrefix: @"0x"] || [value hasPrefix: @"0X"])
        {
          unsigned int byte;

          if (![scanner scanHexInt: &byte] || byte > 255)
            return NO;
          number = byte / 255.0;
        }
      else if (![scanner scanDouble: &number])
        return NO;
      if (![scanner isAtEnd])
        return NO;
    }
  else
    return NO;
  if (!isfinite(number) || number < 0 || number > 1)
    return NO;
  *result = number;
  return YES;
}

@implementation GSAssetCatalog

+ (NSString *) pathForImageNamed: (NSString *)name
                        inBundle: (NSBundle *)bundle
                           image: (NSImage **)result
{
  NSString *folder;
  NSDictionary *set = asset(bundle, name, @"imageset", &folder);
  NSArray *entries = variants([set objectForKey: @"images"]);
  NSDictionary *entry;
  NSString *path = nil;
  NSImage *image = nil;
  int scale;

  for (scale = 1; scale <= 3 && entries != nil; scale++)
    {
      NSString *slot = [NSString stringWithFormat: @"%dx", scale];

      for (entry in entries)
        {
          id density = [entry objectForKey: @"scale"];
          NSString *source;
          NSImageRep *rep;
          NSSize size;

          if (![(density ? density : @"1x") isEqual: slot])
            continue;
          source = payloadPath(folder, entry);
          if (source == nil)
            continue;
          if (result == NULL)
            return source;
          rep = [NSImageRep imageRepWithContentsOfFile: source];
          if (rep == nil)
            continue;
          size = [rep size];
          if ([rep pixelsWide] > 0 && [rep pixelsHigh] > 0)
            {
              size = NSMakeSize((CGFloat)[rep pixelsWide] / scale,
                                (CGFloat)[rep pixelsHigh] / scale);
              [rep setSize: size];
            }
          if (image == nil)
            {
              image = AUTORELEASE([[[[GSTheme theme] imageClass] alloc]
                initWithSize: size]);
              path = source;
            }
          [image addRepresentation: rep];
          break;
        }
    }
  if (image != nil)
    {
      NSDictionary *props = dictionary([set objectForKey: @"properties"]);

      if ([[props objectForKey: @"template-rendering-intent"] isEqual: @"template"])
        [image setTemplate: YES];
      *result = image;
    }
  return path;
}

+ (NSColor *) colorNamed: (NSString *)name inBundle: (NSBundle *)bundle
{
  NSString *folder;
  NSDictionary *set = asset(bundle, name, @"colorset", &folder);
  NSDictionary *entry;

  for (entry in variants([set objectForKey: @"colors"]))
    {
      NSDictionary *color = dictionary([entry objectForKey: @"color"]);
      NSDictionary *values = dictionary([color objectForKey: @"components"]);
      id space = [color objectForKey: @"color-space"];
      id alpha = [values objectForKey: @"alpha"];
      CGFloat r, g, b, a = 1;

      if (alpha && !component(alpha, &a))
        continue;
      if ([space isEqual: @"srgb"]
          && component([values objectForKey: @"red"], &r)
          && component([values objectForKey: @"green"], &g)
          && component([values objectForKey: @"blue"], &b))
        return [NSColor colorWithSRGBRed: r green: g blue: b alpha: a];
      if ([space isEqual: @"gray-gamma-22"]
          && component([values objectForKey: @"white"], &r))
        return [NSColor colorWithGenericGamma22White: r alpha: a];
    }
  return nil;
}

+ (NSString *) dataPathForName: (NSString *)name inBundle: (NSBundle *)bundle
{
  NSString *folder;
  NSDictionary *set = asset(bundle, name, @"dataset", &folder);
  NSDictionary *entry;

  for (entry in variants([set objectForKey: @"data"]))
    {
      NSString *path = payloadPath(folder, entry);

      if (path != nil)
        return path;
    }
  return nil;
}
@end
