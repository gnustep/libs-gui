/* The Find panel is laid out for the English titles.  A translated title can
   be longer than the control that shows it, so the panel widens its controls
   to fit the titles of the user's language.  The panel needs the theme and
   window backend, so the set is skipped when the backend is unavailable. */
#include "Testing.h"

#include <Foundation/NSArray.h>
#include <Foundation/NSAutoreleasePool.h>
#include <Foundation/NSEnumerator.h>
#include <Foundation/NSString.h>
#include <Foundation/NSUserDefaults.h>

#include <AppKit/NSApplication.h>
#include <AppKit/NSButton.h>
#include <AppKit/NSMenuItem.h>
#include <AppKit/NSTextField.h>
#include <AppKit/NSTextView.h>
#include <AppKit/NSWindow.h>

static int clipped = 0;
static int checked = 0;

static void
checkTitlesFit(NSView *view)
{
  NSEnumerator *e;
  NSView *sub;

  if ([view isKindOfClass: [NSButton class]]
    || ([view isKindOfClass: [NSTextField class]]
      && ![(NSTextField *)view isEditable]
      && [[(NSTextField *)view stringValue] length] > 0))
    {
      CGFloat need = ceil([[(NSControl *)view cell] cellSize].width);

      checked++;
      if (NSWidth([view frame]) < need)
        {
          clipped++;
          NSLog(@"%@ is %g wide and needs %g", [(NSControl *)view
            isKindOfClass: [NSButton class]] ? [(NSButton *)view title]
            : [(NSTextField *)view stringValue], NSWidth([view frame]), need);
        }
    }
  e = [[view subviews] objectEnumerator];
  while ((sub = [e nextObject]) != nil)
    {
      checkTitlesFit(sub);
    }
}

int
main(int argc, char **argv)
{
  START_SET("NSTextView find panel fit")

  [NSUserDefaults setUserLanguages: [NSArray arrayWithObject: @"German"]];

  NS_DURING
    {
      [NSApplication sharedApplication];
    }
  NS_HANDLER
    {
      if ([[localException name] isEqualToString: NSInternalInconsistencyException])
        SKIP("It looks like GNUstep backend is not yet installed")
    }
  NS_ENDHANDLER

  NS_DURING
    {
      NSTextView *tv = AUTORELEASE([[NSTextView alloc] init]);
      NSMenuItem *item = AUTORELEASE([[NSMenuItem alloc]
        initWithTitle: @"Find" action: NULL keyEquivalent: @""]);
      NSEnumerator *e;
      NSWindow *w;

      [item setTag: NSFindPanelActionShowFindPanel];
      [tv performFindPanelAction: item];
      e = [[NSApp windows] objectEnumerator];
      while ((w = [e nextObject]) != nil)
        {
          checkTitlesFit([w contentView]);
        }
      NEED(PASS(checked >= 8, "the titles of the find panel were checked"))
      PASS(clipped == 0, "no title of the find panel is wider than its control");
    }
  NS_HANDLER
    {
      PASS(0, "showing the find panel raised %@", localException);
    }
  NS_ENDHANDLER

  END_SET("NSTextView find panel fit")
  return 0;
}
