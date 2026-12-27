/* GSHorizontalTypesetter must not start a line with a character that
   may not start one (closing brackets, punctuation, small kana) nor end
   it with one that may not end one (opening brackets), and may break
   between an ideograph and the Latin text next to it.  The typesetter
   uses the font backend, so the set is skipped when it is unavailable.
*/
#include "Testing.h"

#include <Foundation/NSAutoreleasePool.h>
#include <Foundation/NSGeometry.h>
#include <Foundation/NSString.h>
#include <Foundation/NSDictionary.h>

#include <AppKit/NSApplication.h>
#include <AppKit/NSAttributedString.h>
#include <AppKit/NSFont.h>
#include <AppKit/NSTextStorage.h>
#include <AppKit/NSLayoutManager.h>
#include <AppKit/NSTextContainer.h>
#include <AppKit/NSParagraphStyle.h>

static NSLayoutManager *
layout(NSString *text, CGFloat width)
{
  NSFont *font = [NSFont userFontOfSize: 12.0];
  NSDictionary *attrs = [NSDictionary dictionaryWithObjectsAndKeys:
    font, NSFontAttributeName, nil];
  NSTextStorage *ts = AUTORELEASE([[NSTextStorage alloc]
    initWithString: text attributes: attrs]);
  NSLayoutManager *lm = AUTORELEASE([[NSLayoutManager alloc] init]);
  NSTextContainer *tc = AUTORELEASE([[NSTextContainer alloc]
    initWithContainerSize: NSMakeSize(width, 10000)]);

  [tc setLineFragmentPadding: 0.0];
  [ts addLayoutManager: lm];
  [lm addTextContainer: tc];
  [lm glyphRangeForTextContainer: tc];
  return lm;
}

/* The glyph index at which the line fragment containing glyph starts. */
static NSUInteger
lineStart(NSLayoutManager *lm, NSUInteger glyph)
{
  NSRange r;

  [lm lineFragmentRectForGlyphAtIndex: glyph effectiveRange: &r];
  return r.location;
}

int
main(int argc, char **argv)
{
  START_SET("GSHorizontalTypesetter kinsoku")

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
      NSLayoutManager *lm;
      CGFloat w;

      lm = layout(@"ああああああああ", 10000);
      w = NSWidth([lm usedRectForTextContainer:
        [[lm textContainers] objectAtIndex: 0]]) / 8.0;
      if (w <= 0.0)
        {
          SKIP("The font has no advance for hiragana")
        }

      lm = layout(@"ああああ。ああ", w * 4.5);
      PASS(lineStart(lm, 4) != 4,
        "a line does not start with an ideographic full stop");

      lm = layout(@"あああ「ああ", w * 4.5);
      PASS(lineStart(lm, 4) != 4,
        "a line does not start with the glyph that follows an opening bracket");
      PASS(lineStart(lm, 3) == 3,
        "an opening bracket moves to the next line");

      lm = layout(@"あああッああ", w * 3.5);
      PASS(lineStart(lm, 3) != 3,
        "a line does not start with a small kana");

      lm = layout(@"ああああabcdef", w * 4.0 + 1.0);
      PASS(lineStart(lm, 4) == 4,
        "a line breaks between an ideograph and Latin text after it");

    }
  NS_HANDLER
    {
      PASS(0, "kinsoku layout raised %@", localException);
    }
  NS_ENDHANDLER

  END_SET("GSHorizontalTypesetter kinsoku")
  return 0;
}
