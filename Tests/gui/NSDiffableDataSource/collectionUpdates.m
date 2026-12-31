/* Collection view changes, flow layout boundaries and background applies. */
#import "Testing.h"
#import <Foundation/Foundation.h>
#import <AppKit/AppKit.h>
#import <AppKit/AppKitExceptions.h>
#import <GNUstepBase/GSBlocks.h>

static NSIndexPath *
path(NSInteger section, NSInteger item)
{
  return [NSIndexPath indexPathForItem: item inSection: section];
}

@interface UpdateSource : NSObject <NSCollectionViewDataSource,
  NSCollectionViewDiffableDataSourceDelegate,
  NSTableViewDiffableDataSourceDelegate>
{
@public
  NSInteger sections;
  NSInteger counts[3];
  NSInteger made;
  NSInteger displayed;
  NSInteger ended;
  NSInteger callbacks;
  NSInteger blocks;
  BOOL wrongThread;
  BOOL failNextItem;
  NSConditionLock *submitted;
}

@end

@implementation UpdateSource

- (id) init
{
  self = [super init];
  if (self != nil)
    {
      submitted = [[NSConditionLock alloc] initWithCondition: 0];
    }
  return self;
}

- (void) dealloc
{
  RELEASE(submitted);
  DEALLOC;
}

- (NSInteger) numberOfSectionsInCollectionView: (NSCollectionView *)view
{
  return sections;
}

- (NSInteger) collectionView: (NSCollectionView *)view
      numberOfItemsInSection: (NSInteger)s
{
  return counts[s];
}

- (NSCollectionViewItem *) collectionView: (NSCollectionView *)view
      itemForRepresentedObjectAtIndexPath: (NSIndexPath *)index
{
  NSCollectionViewItem *item = AUTORELEASE([[NSCollectionViewItem alloc] init]);

  wrongThread |= ![NSThread isMainThread];
  if (failNextItem)
    {
      failNextItem = NO;
      [NSException raise: NSInvalidArgumentException format: @"Item failed"];
    }
  made++;
  [item setView: AUTORELEASE([[NSView alloc] initWithFrame:
    NSMakeRect(0, 0, 30, 20)])];
  return item;
}

- (NSCollectionViewItem *) collectionView: (NSCollectionView *)view
                        itemForIdentifier: (id)value
                              atIndexPath: (NSIndexPath *)index
{
  return [self collectionView: view itemForRepresentedObjectAtIndexPath: index];
}

- (NSView *) tableView: (NSTableView *)view viewForIdentifier: (id)value
           tableColumn: (NSTableColumn *)column row: (NSInteger)row
{
  wrongThread |= ![NSThread isMainThread];
  return AUTORELEASE([[NSView alloc] init]);
}

- (NSView *) collectionView: (NSCollectionView *)view
  viewForSupplementaryElementOfKind: (NSString *)kind
                atIndexPath: (NSIndexPath *)index
{
  wrongThread |= ![NSThread isMainThread];
  return [view makeSupplementaryViewOfKind: kind
                            withIdentifier: @"boundary"
                              forIndexPath: index];
}

- (void) collectionView: (NSCollectionView *)view
  willDisplaySupplementaryView: (NSView *)element
         forElementKind: (NSString *)kind
                atIndexPath: (NSIndexPath *)index
{
  displayed++;
}

- (void) collectionView: (NSCollectionView *)view
  didEndDisplayingSupplementaryView: (NSView *)element
       forElementOfKind: (NSString *)kind
                atIndexPath: (NSIndexPath *)index
{
  ended++;
}

- (void) diffableDataSource: (id)source
          didApplySnapshot: (NSDiffableDataSourceSnapshot *)snapshot
{
  wrongThread |= ![NSThread isMainThread];
  callbacks++;
}

- (void) submit: (NSArray *)sources
{
  ENTER_POOL
  NSDiffableDataSourceSnapshot *snapshot =
    [[NSDiffableDataSourceSnapshot alloc] init];
  NSCollectionViewDiffableDataSource *collection = [sources objectAtIndex: 0];
  NSTableViewDiffableDataSource *table = [sources objectAtIndex: 1];

#if __has_feature(blocks)
  GSDiffableDataSourceCompletionBlock done = ^{
    wrongThread |= ![NSThread isMainThread];
    blocks++;
  };
#endif

  [snapshot appendSectionsWithIdentifiers:
    [NSArray arrayWithObject: @"section"]];
  [snapshot appendItemsWithIdentifiers:
    [NSArray arrayWithObject: @"background item"]];
#if __has_feature(blocks)
  [collection applySnapshot: snapshot animatingDifferences: YES
          completionHandler: done];
  [table applySnapshot: snapshot animatingDifferences: NO completion: done];
#else
  [collection applySnapshot: snapshot animatingDifferences: YES];
  [table applySnapshot: snapshot animatingDifferences: NO];
#endif
  [snapshot deleteAllItems];
  RELEASE(snapshot);
  LEAVE_POOL
  [submitted lock];
  [submitted unlockWithCondition: 1];
}

@end

int
main(void)
{
  NSRect frame = NSMakeRect(0, 0, 320, 240);
  NSString *header = NSCollectionElementKindSectionHeader;
  NSString *footer = NSCollectionElementKindSectionFooter;
  NSCollectionView *view;
  NSCollectionViewFlowLayout *layout;
  NSCollectionViewFlowLayout *decoded;
  NSData *archive;
  UpdateSource *source;
  NSWindow *window;
  NSView *h;
  NSView *f;
  NSCollectionViewItem *saved;
  NSInteger made;
  NSCollectionViewDiffableDataSource *collection;
  NSTableView *table;
  NSTableViewDiffableDataSource *tableData;
  NSDate *limit;
  BOOL ready;
#if __has_feature(blocks)
  BLOCK_SCOPE NSUInteger finished = 0;
  BLOCK_SCOPE NSUInteger cancelled = 0;
#endif

  START_SET("Collection updates")
  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqual: NSInternalInconsistencyException]
      || [[localException name] isEqual: NSWindowServerCommunicationException])
      {
        SKIP("No GNUstep display backend available")
      }
    [localException raise];
  NS_ENDHANDLER

  view = AUTORELEASE([[NSCollectionView alloc] initWithFrame: frame]);
  layout = AUTORELEASE([[NSCollectionViewFlowLayout alloc] init]);
  source = AUTORELEASE([[UpdateSource alloc] init]);
  window = AUTORELEASE([[NSWindow alloc]
    initWithContentRect: frame
              styleMask: NSTitledWindowMask
                backing: NSBackingStoreBuffered
                  defer: NO]);

  [window setContentView: view];
  [layout setHeaderReferenceSize: NSMakeSize(12, 22)];
  [layout setFooterReferenceSize: NSMakeSize(8, 16)];
  [layout setItemSize: NSMakeSize(30, 20)];
  archive = [NSKeyedArchiver archivedDataWithRootObject: layout];
  decoded = [NSKeyedUnarchiver unarchiveObjectWithData: archive];
  PASS(NSEqualSizes([decoded headerReferenceSize], NSMakeSize(12, 22))
       && NSEqualSizes([decoded footerReferenceSize], NSMakeSize(8, 16)),
       "Keyed archives preserve both supplementary sizes");
  archive = [NSArchiver archivedDataWithRootObject: layout];
  decoded = [NSUnarchiver unarchiveObjectWithData: archive];
  PASS(NSEqualSizes([decoded headerReferenceSize], NSMakeSize(12, 22))
       && NSEqualSizes([decoded footerReferenceSize], NSMakeSize(8, 16)),
       "Unkeyed archives preserve both supplementary sizes");

  [view setCollectionViewLayout: layout];
  [view registerClass: [NSView class]
    forSupplementaryViewOfKind: header withIdentifier: @"boundary"];
  [view registerClass: [NSTextField class]
    forSupplementaryViewOfKind: footer withIdentifier: @"boundary"];
  [view setDelegate: (id)source];
  source->sections = 2;
  source->counts[0] = 3;
  [view setDataSource: source];
  h = [view supplementaryViewForElementKind: header atIndexPath: path(0, 0)];
  f = [view supplementaryViewForElementKind: footer atIndexPath: path(0, 0)];
  PASS([h superview] == view && [f isKindOfClass: [NSTextField class]]
       && [[f identifier] isEqual: @"boundary"],
       "Registrations are scoped to the kind");
  PASS(NSHeight([h frame]) == 22 && NSMinY([f frame]) == 42
       && [layout collectionViewContentSize].height == 96,
       "Headers and footers reserve space even for the empty section");
  PASS([[view visibleSupplementaryViewsOfKind: header] count] == 2
       && [[view indexPathsForVisibleSupplementaryElementsOfKind: footer]
            containsObject: path(1, 0)]
       && source->displayed == 4,
       "Both kinds are displayed and indexed separately");
  PASS([[layout layoutAttributesForElementsInRect: frame] count] == 7,
       "The layout enumerates three items and four boundaries");
  [layout setScrollDirection: NSCollectionViewScrollDirectionHorizontal];
  [view reloadData];
  h = [view supplementaryViewForElementKind: header atIndexPath: path(0, 0)];
  PASS(NSWidth([h frame]) == 12
       && [layout collectionViewContentSize].width == 70 && source->ended == 4,
       "Horizontal flow uses boundary widths and retires old views");

  h = [view supplementaryViewForElementKind: header atIndexPath: path(1, 0)];
  [view setSelectable: YES];
  [view setSelectionIndexPaths: [NSSet setWithObject: path(0, 1)]];
  saved = [view itemAtIndexPath: path(0, 1)];
  made = source->made;
  source->counts[0] = 2;
  source->counts[1] = 1;
  [view moveItemAtIndexPath: path(0, 1) toIndexPath: path(1, 0)];
  PASS([view itemAtIndexPath: path(1, 0)] == saved && source->made == made
       && [[view selectionIndexPaths] containsObject: path(1, 0)],
       "Cross-section move preserves the item and selection");
  source->counts[1] = 2;
  [view insertItemsAtIndexPaths: [NSSet setWithObject: path(1, 0)]];
  PASS([view itemAtIndexPath: path(1, 1)] == saved && source->made == made + 1,
       "An insertion shifts existing items");
  source->counts[1] = 1;
  [view deleteItemsAtIndexPaths: [NSSet setWithObject: path(1, 0)]];
  PASS([view itemAtIndexPath: path(1, 0)] == saved,
       "Deleting the inserted item reverses the shift");
  source->counts[0] = 1;
  source->counts[1] = 2;
  [view moveSection: 1 toSection: 0];
  PASS([view itemAtIndexPath: path(0, 0)] == saved,
       "Moving a section preserves its items");
  PASS([view supplementaryViewForElementKind: header
                              atIndexPath: path(0, 0)] == h
       && source->displayed == 8,
       "Supplementary views follow their section across updates");
  source->sections = 3;
  source->counts[2] = 2;
  source->counts[1] = 1;
  source->counts[0] = 0;
  [view insertSections: [NSIndexSet indexSetWithIndex: 0]];
  PASS([view itemAtIndexPath: path(1, 0)] == saved,
       "Inserting an empty section reindexes items");
  source->sections = 2;
  source->counts[0] = 1;
  source->counts[1] = 2;
  [view deleteSections: [NSIndexSet indexSetWithIndex: 0]];
  PASS([view itemAtIndexPath: path(0, 0)] == saved,
       "Section deletion restores item paths");
  PASS_EXCEPTION([view moveItemAtIndexPath: path(0, 0) toIndexPath: path(1, 9)],
                 NSInternalInconsistencyException,
       "Invalid move destination is rejected");
  PASS([view itemAtIndexPath: path(0, 0)] == saved,
       "Invalid moves leave items intact");
#if __has_feature(blocks)
  [view performBatchUpdates: ^{
    source->counts[0] = 2;
    source->counts[1] = 1;
    [view insertItemsAtIndexPaths: [NSSet setWithObject: path(0, 0)]];
    [view moveItemAtIndexPath: path(0, 0) toIndexPath: path(1, 0)];
    [view moveItemAtIndexPath: path(1, 1) toIndexPath: path(0, 1)];
    [view deleteItemsAtIndexPaths: [NSSet setWithObject: path(1, 0)]];
  } completionHandler: ^(BOOL completed) {
    if (completed)
      {
        finished++;
      }
  }];
  PASS(finished == 1 && [view itemAtIndexPath: path(1, 0)] == saved,
       "A mixed batch maps original to final positions and completes once");
  [window orderFront: nil];
  [window display];
  [view performBatchUpdates: ^{
    [view moveItemAtIndexPath: path(0, 0) toIndexPath: path(0, 1)];
  } completionHandler: ^(BOOL completed) {
    if (!completed)
      {
        cancelled++;
      }
  }];
  PASS(cancelled == 0, "The visible move starts without cancellation");
  [view reloadData];
  PASS(cancelled == 1,
       "Reloading cancels the animation and reports failure once");
  [window orderOut: nil];
#endif
  source->sections = 0;
  [view reloadData];
  PASS([view supplementaryViewForElementKind: header
                              atIndexPath: path(0, 0)] == nil
       && [[view visibleSupplementaryViewsOfKind: footer] count] == 0,
       "Zero sections remove the previous boundaries");

  collection = AUTORELEASE([[NSCollectionViewDiffableDataSource alloc]
    initWithCollectionView: view delegate: source]);
  table = AUTORELEASE([[NSTableView alloc] initWithFrame: frame]);
  [table setUsesAlternatingRowBackgroundColors: YES];
  tableData = AUTORELEASE([[NSTableViewDiffableDataSource alloc]
    initWithTableView: table delegate: source]);
  [NSThread detachNewThreadSelector: @selector(submit:) toTarget: source
    withObject: [NSArray arrayWithObjects: collection, tableData, nil]];
  limit = [NSDate dateWithTimeIntervalSinceNow: 3];
  ready = [source->submitted lockWhenCondition: 1 beforeDate: limit];
  if (ready)
    {
      [source->submitted unlock];
    }
  PASS(ready && source->callbacks == 0,
       "Background submissions return before presentation");
  while (source->callbacks < 2 && [limit timeIntervalSinceNow] > 0)
    {
      [[NSRunLoop currentRunLoop] runUntilDate:
        [NSDate dateWithTimeIntervalSinceNow: 0.01]];
    }
  PASS(!source->wrongThread && source->callbacks == 2,
       "Both sources update views and notify delegates on the main thread");
#if __has_feature(blocks)
  PASS(source->blocks == 2, "Both main-thread completion adapters ran once");
#endif
  PASS([table numberOfRows] == 1 && [[collection snapshot] numberOfItems] == 1
       && [view supplementaryViewForElementKind: header
                                 atIndexPath: path(0, 0)] != nil,
       "Queued snapshots preserve items and display supplementary views");
  source->failNextItem = YES;
  [view setPostsFrameChangedNotifications: YES];
  PASS_EXCEPTION([view reloadData], NSInvalidArgumentException,
                 "An item provider exception reaches the caller");
  made = source->made;
  [view reloadData];
  PASS(source->made == made + 1 && [view postsFrameChangedNotifications],
       "A failed provider can be retried with notifications restored");
  [table setDataSource: nil];
  [view setDataSource: nil];
  [view setPrefetchDataSource: nil];
  [view setDelegate: nil];
  END_SET("Collection updates")
  return 0;
}
