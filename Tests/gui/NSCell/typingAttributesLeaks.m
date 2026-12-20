#import "ObjectTesting.h"
#import <Foundation/NSAutoreleasePool.h>
#import <Foundation/NSDebug.h>
#import <AppKit/NSApplication.h>
#import <AppKit/NSImage.h>
#import <AppKit/NSParagraphStyle.h>
#import <AppKit/NSSecureTextField.h>
#import <AppKit/NSSegmentedCell.h>
#import <AppKit/NSTextFieldCell.h>

/* Drawing cell text builds its typing attributes with
 * -_nonAutoreleasedTypingAttributes, which returns a retained dictionary
 * holding a fresh paragraph style.  Every caller has to release it, or
 * each draw leaks one dictionary and one paragraph style.
 */

static int
leakedStylesAfterDrawing(NSCell *cell, NSImage *image)
{
  NSAutoreleasePool *pool;
  NSRect frame = NSMakeRect(0, 0, 60, 20);
  Class styleClass = [NSMutableParagraphStyle class];
  int before;
  int i;

  [image lockFocus];
  [cell drawWithFrame: frame inView: nil];
  [image unlockFocus];

  pool = [NSAutoreleasePool new];
  before = GSDebugAllocationCount(styleClass);
  [image lockFocus];
  for (i = 0; i < 10; i++)
    {
      [cell drawWithFrame: frame inView: nil];
    }
  [image unlockFocus];
  [pool drain];
  return GSDebugAllocationCount(styleClass) - before;
}

int main()
{
  NSAutoreleasePool *arp = [NSAutoreleasePool new];
  NSImage *image;
  NSSegmentedCell *truncated;
  NSTextFieldCell *field;
  NSSecureTextFieldCell *secure;
  int leaked;

  START_SET("NSCell typing attributes leaks")

  NS_DURING
    {
      [NSApplication sharedApplication];
    }
  NS_HANDLER
    {
      if ([[localException name]
	isEqualToString: NSInternalInconsistencyException])
	{
	  SKIP("It looks like GNUstep backend is not yet installed")
	}
    }
  NS_ENDHANDLER

  GSDebugAllocationActive(YES);
  image = AUTORELEASE([[NSImage alloc] initWithSize: NSMakeSize(200, 40)]);

  truncated = AUTORELEASE([[NSSegmentedCell alloc] init]);
  [truncated setSegmentCount: 1];
  [truncated setLabel: @"A label far too long for its narrow segment"
           forSegment: 0];
  [truncated setWidth: 40 forSegment: 0];
  [truncated setLineBreakMode: NSLineBreakByTruncatingTail];
  leaked = leakedStylesAfterDrawing(truncated, image);
  PASS(leaked == 0,
    "truncated text drawing frees its attributes (%d more styles)", leaked)

  field = AUTORELEASE([[NSTextFieldCell alloc] initTextCell: @""]);
  [field setPlaceholderString: @"Search"];
  leaked = leakedStylesAfterDrawing(field, image);
  PASS(leaked == 0,
    "text field placeholder drawing frees its attributes (%d more styles)",
    leaked)

  secure = AUTORELEASE([[NSSecureTextFieldCell alloc] initTextCell: @"secret"]);
  leaked = leakedStylesAfterDrawing(secure, image);
  PASS(leaked == 0,
    "secure text field drawing frees its attributes (%d more styles)", leaked)

  END_SET("NSCell typing attributes leaks")

  [arp drain];
  return 0;
}
