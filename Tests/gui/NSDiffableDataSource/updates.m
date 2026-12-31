/* Exercise diffable changes through real AppKit views and the run loop. */
#import "Testing.h"
#import <Foundation/Foundation.h>
#import <AppKit/AppKit.h>
#import <AppKit/AppKitExceptions.h>

@interface ListProvider : NSObject
  <NSTableViewDiffableDataSourceDelegate,
   NSCollectionViewDiffableDataSourceDelegate>
{
@public
  NSUInteger requests;
  NSUInteger completions;
  NSInteger count;
}

@end

@implementation ListProvider

- (void) diffableDataSource: (id)source
          didApplySnapshot: (NSDiffableDataSourceSnapshot *)snapshot
{
  completions++;
}

- (NSView *) tableView: (NSTableView *)table viewForIdentifier: (id)item
           tableColumn: (NSTableColumn *)column row: (NSInteger)row
{
  return AUTORELEASE([[NSView alloc] initWithFrame: NSMakeRect(0, 0, 100, 17)]);
}

- (NSView *) tableView: (NSTableView *)table
  viewForSectionIdentifier: (id)section
             inSection: (NSInteger)index
{
  NSTextField *label = AUTORELEASE([[NSTextField alloc] init]);

  [label setEditable: NO];
  [label setBordered: NO];
  [label setStringValue: section];
  return label;
}

- (NSCollectionViewItem *) collectionView: (NSCollectionView *)view
                        itemForIdentifier: (id)identifier
                              atIndexPath: (NSIndexPath *)path
{
  NSCollectionViewItem *item = AUTORELEASE([[NSCollectionViewItem alloc] init]);
  [item setView: AUTORELEASE([[NSView alloc] initWithFrame:
    NSMakeRect(0, 0, 40, 40)])];
  requests++;
  return item;
}

- (NSInteger) numberOfRowsInTableView: (NSTableView *)table
{
  return count;
}

@end

static void
waitForCompletion(ListProvider *provider, NSUInteger previous)
{
  NSDate *limit = [NSDate dateWithTimeIntervalSinceNow: 3];
  NSRunLoop *loop = [NSRunLoop currentRunLoop];

  while (provider->completions == previous && [limit timeIntervalSinceNow] > 0)
    {
      [loop runUntilDate: [NSDate dateWithTimeIntervalSinceNow: 0.01]];
    }
}

int
main(void)
{
  NSRect bounds;
  NSRect narrow;
  NSWindow *window;
  NSScrollView *scroll;
  NSTableView *table;
  ListProvider *provider;
  NSDiffableDataSourceSnapshot *snapshot;
  NSArray *items;
  NSTableViewDiffableDataSource *source;
  NSView *header;
  NSView *cell;
  NSTableRowView *row;
  NSUInteger notifications;
  NSCollectionView *collection;
  NSCollectionViewGridLayout *grid;
  NSCollectionViewDiffableDataSource *data;
  NSIndexPath *zero;
  NSIndexPath *two;
  NSCollectionViewItem *first;
  NSUInteger before;
  NSIndexPath *moved;
#if __has_feature(blocks)
  BLOCK_SCOPE NSUInteger finished;
#endif

  START_SET("Diffable updates")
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
  bounds = NSMakeRect(0, 0, 320, 200);
  window = AUTORELEASE([[NSWindow alloc] initWithContentRect: bounds
    styleMask: NSTitledWindowMask backing: NSBackingStoreBuffered defer: NO]);
  scroll =
    AUTORELEASE([[NSScrollView alloc] initWithFrame: bounds]);
  table = AUTORELEASE([[NSTableView alloc] initWithFrame: bounds]);
  provider = AUTORELEASE([[ListProvider alloc] init]);
  snapshot =
    AUTORELEASE([[NSDiffableDataSourceSnapshot alloc] init]);
  items = [NSArray arrayWithObjects: @"a", @"b", @"c", nil];

  [table setUsesAlternatingRowBackgroundColors: YES];
  [table addTableColumn:
    AUTORELEASE([[NSTableColumn alloc] initWithIdentifier: @"col"])];
  [table addTableColumn:
    AUTORELEASE([[NSTableColumn alloc] initWithIdentifier: @"other"])];
  [scroll setDocumentView: table];
  [window setContentView: scroll];
  source =
    AUTORELEASE([[NSTableViewDiffableDataSource alloc]
    initWithTableView: table delegate: provider]);
  [snapshot appendSectionsWithIdentifiers:
    [NSArray arrayWithObjects: @"empty", @"a", nil]];
  [snapshot appendItemsWithIdentifiers: items];
  [source applySnapshot: snapshot animatingDifferences: NO];
  [window orderFront: nil];
  [window display];
  PASS([table numberOfRows] == 5
       && [source rowForSectionIdentifier: @"empty"] == 0
       && [source rowForSectionIdentifier: @"a"] == 1
       && [source rowForItemIdentifier: @"a"] == 2,
       "Empty and nonempty sections have distinct header rows");
  header = [table viewAtColumn: 0 row: 1 makeIfNecessary: YES];
  PASS([source itemIdentifierForRow: 1] == nil
       && [[source sectionIdentifierForRow: 1] isEqual: @"a"]
       && [[(NSTextField *)header stringValue] isEqual: @"a"]
       && [table viewAtColumn: 1 row: 1 makeIfNecessary: YES] == nil
       && NSWidth([header frame]) == NSWidth([table rectOfRow: 1]),
       "Headers span the table and do not request a cell for each column");
  cell = [table viewAtColumn: 0 row: 2 makeIfNecessary: YES];
  row = [table rowViewAtRow: 2 makeIfNecessary: YES];
  [snapshot moveItemWithIdentifier: @"a" afterItemWithIdentifier: @"c"];
  notifications = provider->completions;
#if __has_feature(blocks)
  finished = 0;
  [source applySnapshot: snapshot animatingDifferences: YES
    completion: ^{ finished++; }];
  PASS(finished == 0, "Visible move has a pending completion");
#else
  [source applySnapshot: snapshot animatingDifferences: YES];
#endif
  PASS(provider->completions == notifications,
       "Table delegate waits for visible changes");
  waitForCompletion(provider, notifications);
  PASS(provider->completions == notifications + 1 && ![row isHidden],
       "Table delegate sees the completed move exactly once");
#if __has_feature(blocks)
  PASS(finished == 1, "Block completion runs once after final presentation");
#endif
  PASS([table rowViewAtRow: 4 makeIfNecessary: NO] == row
       && [table viewAtColumn: 0 row: 4 makeIfNecessary: NO] == cell
       && [table rowForView: cell] == 4 && [table columnForView: cell] == 0,
       "Moving an item preserves its row, cell and reverse lookup");
  [snapshot deleteItemsWithIdentifiers: [NSArray arrayWithObject: @"b"]];
  [snapshot insertItemsWithIdentifiers: [NSArray arrayWithObject: @"d"]
             afterItemWithIdentifier: @"a"];
#if __has_feature(blocks)
  finished = 0;
  [source applySnapshot: snapshot animatingDifferences: YES
    completion: ^{ finished++; }];
  PASS(finished == 0, "Insertion and removal wait for the visible transition");
#else
  [source applySnapshot: snapshot animatingDifferences: YES];
#endif
  PASS([table rowForView: cell] == 3 && [table numberOfRows] == 5,
       "A mixed insertion and deletion shifts surviving views");
  [source applySnapshot: snapshot animatingDifferences: NO];
#if __has_feature(blocks)
  PASS(finished == 1,
       "An interrupting apply finishes the previous transition once");
#endif
  [window orderOut: nil];

  /* The public batch methods also work with a conventional data source. */
  provider->count = 3;
  [table setDataSource: provider];
  row = [table rowViewAtRow: 1 makeIfNecessary: YES];
  [table selectRowIndexes: [NSIndexSet indexSetWithIndex: 1]
    byExtendingSelection: NO];
  [table beginUpdates];
  [table removeRowsAtIndexes: [NSIndexSet indexSetWithIndex: 0]
    withAnimation: 0];
  [table insertRowsAtIndexes: [NSIndexSet indexSetWithIndex: 2]
    withAnimation: 0];
  [table moveRowAtIndex: 0 toIndex: 2];
  [table endUpdates];
  PASS([table rowViewAtRow: 2 makeIfNecessary: NO] == row
       && [table selectedRow] == 2,
       "Nested updates remap row views and selection exactly once");
  [table setDataSource: nil];

  collection =
    AUTORELEASE([[NSCollectionView alloc] initWithFrame: bounds]);
  grid = AUTORELEASE([[NSCollectionViewGridLayout alloc] init]);
  [grid setMinimumItemSize: NSMakeSize(40, 40)];
  [grid setMaximumNumberOfColumns: 4];
  [collection setCollectionViewLayout: grid];
  [scroll setDocumentView: collection];
  data =
    AUTORELEASE([[NSCollectionViewDiffableDataSource alloc]
    initWithCollectionView: collection delegate: provider]);
  [snapshot deleteAllItems];
  [snapshot appendSectionsWithIdentifiers: [NSArray arrayWithObject: @"one"]];
  [snapshot appendItemsWithIdentifiers: items];
  [data applySnapshot: snapshot animatingDifferences: NO];
  [window orderFront: nil];
  [window display];
  zero = [NSIndexPath indexPathForItem: 0 inSection: 0];
  two = [NSIndexPath indexPathForItem: 2 inSection: 0];
  first = [collection itemAtIndexPath: zero];
  before = provider->requests;
  notifications = provider->completions;
  [snapshot moveItemWithIdentifier: @"a" afterItemWithIdentifier: @"c"];
#if __has_feature(blocks)
  finished = 0;
  [data applySnapshot: snapshot animatingDifferences: YES
    completionHandler: ^{ finished++; }];
  PASS(finished == 0, "Collection move waits for animation");
#else
  [data applySnapshot: snapshot animatingDifferences: YES];
#endif
  PASS(provider->completions == notifications,
       "Collection delegate waits for visible changes");
  waitForCompletion(provider, notifications);
  PASS(provider->completions == notifications + 1,
       "Collection delegate receives one notification after the move");
#if __has_feature(blocks)
  PASS(finished == 1, "Collection move completes once");
#endif
  PASS([collection itemAtIndexPath: two] == first
       && [[collection indexPathForItem: first] isEqual: two]
       && provider->requests == before,
         "Collection move reuses the existing item");
  [snapshot deleteItemsWithIdentifiers: [NSArray arrayWithObject: @"b"]];
  [snapshot appendItemsWithIdentifiers: [NSArray arrayWithObject: @"d"]];
  [snapshot reloadItemsWithIdentifiers: [NSArray arrayWithObject: @"c"]];
  [data applySnapshot: snapshot animatingDifferences: YES];
  PASS(provider->requests == before + 2
       && [[collection visibleItems] count] == 3
       && [collection itemAtIndexPath: [data indexPathForItemIdentifier:
         @"a"]] == first,
       "Only inserted and reloaded items need providers");
  [data applySnapshot: [data snapshot] animatingDifferences: YES];
  PASS(provider->requests == before + 2,
       "An unchanged snapshot reuses all collection items");
  snapshot = [data snapshot];
  [snapshot appendSectionsWithIdentifiers: [NSArray arrayWithObject: @"two"]];
  [snapshot appendItemsWithIdentifiers: [NSArray arrayWithObject: @"anchor"]];
  [snapshot moveItemWithIdentifier: @"a" beforeItemWithIdentifier: @"anchor"];
  [data applySnapshot: snapshot animatingDifferences: YES];
  moved = [NSIndexPath indexPathForItem: 0 inSection: 1];
  PASS([collection itemAtIndexPath: moved] == first
       && NSMinY([[first view] frame])
          > NSMinY([[[collection itemAtIndexPath: zero] view] frame]),
       "A cross-section move updates geometry without replacing the item");
  [snapshot moveSectionWithIdentifier: @"two"
    beforeSectionWithIdentifier: @"one"];
  [data applySnapshot: snapshot animatingDifferences: YES];
  PASS([collection itemAtIndexPath: zero] == first
       && [[collection indexPathForItem: first] isEqual: zero],
       "Moving a section reindexes its existing items");
  [window orderOut: nil];
  [grid setMaximumNumberOfColumns: 0];
  [grid setMargins: NSEdgeInsetsMake(0, NSWidth([collection frame]), 0, 50)];
  narrow = [[grid layoutAttributesForItemAtIndexPath: zero] frame];
  PASS(NSWidth(narrow) == 0
       && [grid collectionViewContentSize].width
          == NSWidth([collection frame]) + 50 + [grid minimumItemSize].width,
       "Oversized margins leave one column and no negative item width");
  [collection setDataSource: nil];
  [collection setPrefetchDataSource: nil];

  END_SET("Diffable updates")
  return 0;
}
