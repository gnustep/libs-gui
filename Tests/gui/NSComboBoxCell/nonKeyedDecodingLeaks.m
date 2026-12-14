#import "ObjectTesting.h"
#import <Foundation/NSArchiver.h>
#import <Foundation/NSAutoreleasePool.h>
#import <Foundation/NSData.h>
#import <AppKit/NSApplication.h>
#import <AppKit/NSComboBoxCell.h>

/* A combo box cell decoded from a non-keyed archive must own its item
 * list exactly once, so that releasing the cell frees the items.
 */

static int itemDeallocs = 0;

@interface CountingItem : NSObject <NSCoding>
@end

@implementation CountingItem
- (void) dealloc
{
  itemDeallocs++;
  [super dealloc];
}
- (void) encodeWithCoder: (NSCoder *)aCoder
{
}
- (id) initWithCoder: (NSCoder *)aDecoder
{
  return [super init];
}
@end

int main()
{
  NSAutoreleasePool *arp = [NSAutoreleasePool new];
  NSAutoreleasePool *pool;
  NSData *data;
  NSComboBoxCell *cell;

  START_SET("NSComboBoxCell non-keyed decoding leaks")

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

  pool = [NSAutoreleasePool new];
  cell = [[NSComboBoxCell alloc] initTextCell: @"cell"];
  [cell addItemWithObjectValue: AUTORELEASE([CountingItem new])];
  data = RETAIN([NSArchiver archivedDataWithRootObject: cell]);
  RELEASE(cell);
  [pool drain];
  pool = [NSAutoreleasePool new];
  itemDeallocs = 0;

  cell = RETAIN([NSUnarchiver unarchiveObjectWithData: data]);
  PASS([cell numberOfItems] == 1
    && [[cell itemObjectValueAtIndex: 0] isKindOfClass: [CountingItem class]],
    "decoded cell has the item")
  [pool drain];
  pool = [NSAutoreleasePool new];
  RELEASE(cell);
  [pool drain];
  pool = [NSAutoreleasePool new];

  PASS(itemDeallocs == 1,
    "item list is freed with the decoded cell (deallocs %d)", itemDeallocs)

  [pool drain];
  RELEASE(data);

  END_SET("NSComboBoxCell non-keyed decoding leaks")

  [arp drain];
  return 0;
}
