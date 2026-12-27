#include "Testing.h"

#include <Foundation/NSAutoreleasePool.h>
#include <Foundation/NSArray.h>
#include <Foundation/NSString.h>

#include <AppKit/NSApplication.h>
#include <AppKit/NSClipView.h>
#include <AppKit/NSImage.h>
#include <AppKit/NSToolbar.h>
#include <AppKit/NSToolbarItem.h>
#include <AppKit/NSWindow.h>

@class GSToolbarView;

@interface NSToolbar (ClipViewHeightTest)
- (GSToolbarView *) _toolbarView;
@end

@interface TBClipDelegate : NSObject
@end

@implementation TBClipDelegate
- (NSToolbarItem *) toolbar: (NSToolbar *)tb
      itemForItemIdentifier: (NSString *)ident
  willBeInsertedIntoToolbar: (BOOL)flag
{
  NSToolbarItem *item = AUTORELEASE([[NSToolbarItem alloc]
    initWithItemIdentifier: ident]);

  [item setLabel: ident];
  [item setImage: [NSImage imageNamed: @"NSApplicationIcon"]];
  return item;
}
- (NSArray *) toolbarAllowedItemIdentifiers: (NSToolbar *)tb
{
  return [NSArray arrayWithObjects: @"One", @"Two", @"Three", nil];
}
- (NSArray *) toolbarDefaultItemIdentifiers: (NSToolbar *)tb
{
  return [NSArray arrayWithObjects: @"One", @"Two", @"Three", nil];
}
@end

int
main(int argc, char **argv)
{
  START_SET("NSToolbar clip view height")

  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  NS_DURING
    {
      NSWindow *w = AUTORELEASE([[NSWindow alloc]
        initWithContentRect: NSMakeRect(100, 100, 500, 200)
                  styleMask: NSTitledWindowMask | NSResizableWindowMask
                    backing: NSBackingStoreBuffered
                      defer: NO]);
      NSToolbar *t = AUTORELEASE([[NSToolbar alloc]
        initWithIdentifier: @"clipViewHeight"]);
      NSView *tv;
      NSView *clip = nil;
      NSEnumerator *e;
      NSView *v;
      int i;
      BOOL same = YES;

      [t setDelegate: AUTORELEASE([[TBClipDelegate alloc] init])];
      [t setDisplayMode: NSToolbarDisplayModeIconOnly];
      [w setToolbar: t];
      [w orderFront: nil];

      tv = (NSView *)[t _toolbarView];
      e = [[tv subviews] objectEnumerator];
      while ((v = [e nextObject]) != nil)
        {
          if ([v isKindOfClass: [NSClipView class]])
            {
              clip = v;
            }
        }
      PASS(clip != nil, "the toolbar view has a clip view");

      for (i = 0; i < 14; i++)
        {
          NSRect frame = [w frame];

          frame.size.width = 520 - i * 37;
          [w setFrame: frame display: YES];
          if ([clip frame].size.height
              < [tv frame].size.height - 1.0 - 0.0001)
            {
              same = NO;
            }
        }
      PASS(same, "the clip view keeps the height of the toolbar view "
        "through window resizes (%g of %g)", [clip frame].size.height,
        [tv frame].size.height);
    }
  NS_HANDLER
    PASS(0, "raised %s", [[localException description] UTF8String]);
  NS_ENDHANDLER

  END_SET("NSToolbar clip view height")
  return 0;
}
