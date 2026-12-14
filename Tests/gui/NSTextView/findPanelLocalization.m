/* The Find panel is loaded from a panel file that exists in English and
   Spanish only; its titles are looked up in the GSFindPanel strings table so
   that other languages get a translated panel.  The panel needs the theme and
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
#include <AppKit/NSTextView.h>
#include <AppKit/NSWindow.h>

static NSString *
titleOfButtonWithAction(NSView *view, SEL action)
{
  NSEnumerator *e = [[view subviews] objectEnumerator];
  NSView *sub;

  if ([view isKindOfClass: [NSButton class]]
    && sel_isEqual([(NSButton *)view action], action))
    {
      return [(NSButton *)view title];
    }
  while ((sub = [e nextObject]) != nil)
    {
      NSString *title = titleOfButtonWithAction(sub, action);

      if (title != nil)
        {
          return title;
        }
    }
  return nil;
}

static NSString *
titleInWindows(SEL action)
{
  NSEnumerator *e = [[NSApp windows] objectEnumerator];
  NSWindow *w;

  while ((w = [e nextObject]) != nil)
    {
      NSString *title = titleOfButtonWithAction([w contentView], action);

      if (title != nil)
        {
          return title;
        }
    }
  return nil;
}

int
main(int argc, char **argv)
{
  START_SET("NSTextView find panel localization")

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
      NSString *next;
      NSString *previous;

      [item setTag: NSFindPanelActionShowFindPanel];
      [tv performFindPanelAction: item];
      next = titleInWindows(@selector(findNext:));
      previous = titleInWindows(@selector(findPrevious:));
      NEED(PASS(next != nil, "the find panel is shown"))
      PASS([next isEqual: @"Weiter"],
        "the Next button is translated into the user's language (%@)", next);
      PASS([previous isEqual: [NSString stringWithUTF8String: "Zur\303\274ck"]],
        "the Previous button is translated into the user's language (%@)",
        previous);
    }
  NS_HANDLER
    {
      PASS(0, "showing the find panel raised %@", localException);
    }
  NS_ENDHANDLER

  END_SET("NSTextView find panel localization")
  return 0;
}
