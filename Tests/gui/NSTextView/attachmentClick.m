/* Regression for NSTextView mouseDown: attachment cell frames must use the
 * character index without fraction rounding.  A single click on the right
 * half of a wide attachment glyph must reach the attachment cell; using
 * startIndex (respectFraction YES) points at the following character and
 * shifts the cell frame so trackMouse rejects the click.
 */
#include "Testing.h"

#include <Foundation/NSAttributedString.h>
#include <Foundation/NSAutoreleasePool.h>
#include <Foundation/NSGeometry.h>
#include <Foundation/NSString.h>

#include <AppKit/NSApplication.h>
#include <AppKit/NSEvent.h>
#include <AppKit/NSLayoutManager.h>
#include <AppKit/NSTextAttachment.h>
#include <AppKit/NSTextContainer.h>
#include <AppKit/NSTextStorage.h>
#include <AppKit/NSTextView.h>
#include <AppKit/NSWindow.h>

@interface WideAttachmentCell : NSTextAttachmentCell
{
@public
  BOOL tracked;
  NSRect trackedFrame;
}
@end

@implementation WideAttachmentCell

- (NSSize) cellSize
{
  return NSMakeSize(80, 24);
}

- (BOOL) trackMouse: (NSEvent *)theEvent
	     inRect: (NSRect)cellFrame
	     ofView: (NSView *)controlView
   atCharacterIndex: (NSUInteger)charIndex
       untilMouseUp: (BOOL)flag
{
  NSPoint point;

  (void)charIndex;
  (void)flag;
  point = [controlView convertPoint: [theEvent locationInWindow] fromView: nil];
  if (![controlView mouse: point inRect: cellFrame])
    return NO;

  tracked = YES;
  trackedFrame = cellFrame;
  return YES;
}

@end

static NSRect
attachmentCellFrameForCharacter(NSTextView *tv, NSUInteger charIndex)
{
  NSLayoutManager *lm = [tv layoutManager];
  NSPoint origin = [tv textContainerOrigin];
  NSUInteger glyphIndex;
  NSRect lfRect;
  NSRect cellFrame;

  glyphIndex = [lm glyphRangeForCharacterRange: NSMakeRange(charIndex, 1)
                          actualCharacterRange: NULL].location;
  lfRect = [lm lineFragmentRectForGlyphAtIndex: glyphIndex
                                  effectiveRange: NULL];
  cellFrame.origin = [lm locationForGlyphAtIndex: glyphIndex];
  cellFrame.origin.x += lfRect.origin.x;
  cellFrame.origin.y += lfRect.origin.y;
  cellFrame.origin.x += origin.x;
  cellFrame.origin.y += origin.y;
  cellFrame.size = [lm attachmentSizeForGlyphAtIndex: glyphIndex];
  cellFrame.origin.y -= cellFrame.size.height;
  return cellFrame;
}

static NSEvent *
leftMouseDownInWindow(NSWindow *window, NSPoint locationInWindow)
{
  return [NSEvent mouseEventWithType: NSLeftMouseDown
                          location: locationInWindow
                     modifierFlags: 0
                         timestamp: 0
                      windowNumber: [window windowNumber]
                           context: nil
                       eventNumber: 1
                        clickCount: 1
                          pressure: 1.0];
}

int
main()
{
  NSTextView *tv;
  NSWindow *window;
  NSTextAttachment *attachment;
  WideAttachmentCell *cell;
  NSMutableAttributedString *text;
  NSRect cellFrame;
  NSPoint clickInView;
  NSPoint clickInWindow;
  static const NSUInteger attachmentCharIndex = 0;

  START_SET("NSTextView attachment click")

  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  NS_DURING
    {
      tv = AUTORELEASE([[NSTextView alloc] initWithFrame: NSMakeRect(0, 0, 400, 80)]);
      window = AUTORELEASE([[NSWindow alloc]
        initWithContentRect: NSMakeRect(0, 0, 400, 80)
                  styleMask: NSBorderlessWindowMask
                    backing: NSBackingStoreBuffered
                      defer: NO]);
      [window setContentView: tv];

      attachment = AUTORELEASE([[NSTextAttachment alloc] init]);
      cell = AUTORELEASE([[WideAttachmentCell alloc] init]);
      [attachment setAttachmentCell: cell];
      text = AUTORELEASE([[NSMutableAttributedString alloc]
        initWithAttributedString:
          [NSAttributedString attributedStringWithAttachment: attachment]]);
      [text appendAttributedString:
        AUTORELEASE([[NSAttributedString alloc] initWithString: @"x"])];
      [[tv textStorage] setAttributedString: text];

      [[tv layoutManager] ensureLayoutForTextContainer: [tv textContainer]];

      cellFrame = attachmentCellFrameForCharacter(tv, attachmentCharIndex);
      PASS(cellFrame.size.width >= 60,
           "attachment glyph is wide enough to split left and right halves");

      /* Right half of the attachment: fraction-through-glyph > 0.5, but index
         without fraction must still be the attachment character. */
      clickInView = NSMakePoint(NSMaxX(cellFrame) - 4, NSMidY(cellFrame));
      clickInWindow = [tv convertPoint: clickInView toView: nil];

      /* mouseDown enters a tracking loop until mouse up; queue it first. */
      [NSApp postEvent: [NSEvent mouseEventWithType: NSLeftMouseUp
                                           location: clickInWindow
                                      modifierFlags: 0
                                          timestamp: 0
                                       windowNumber: [window windowNumber]
                                            context: nil
                                        eventNumber: 2
                                         clickCount: 1
                                           pressure: 0.0]
               atStart: YES];
      [tv mouseDown: leftMouseDownInWindow(window, clickInWindow)];

      PASS(cell->tracked,
           "right half of attachment cell receives mouseDown tracking");
      PASS(NSEqualRects(cell->trackedFrame, cellFrame),
           "attachment click uses the attachment glyph cell frame");
    }
  NS_HANDLER
    {
      NSString *name = [localException name];

      if ([name isEqualToString: NSInternalInconsistencyException]
          || [name isEqualToString: @"NSWindowServerCommunicationException"])
        SKIP("It looks like GNUstep backend is not yet installed")
    }
  NS_ENDHANDLER

  END_SET("NSTextView attachment click")

  return 0;
}