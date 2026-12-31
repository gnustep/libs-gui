/* Exercise diffable changes through real AppKit views and the run loop. */
#import "Testing.h"
#import <Foundation/Foundation.h>
#import <AppKit/AppKit.h>

@interface ListProvider : NSObject
  <NSTableViewDiffableDataSourceDelegate, NSCollectionViewDiffableDataSourceDelegate>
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
- (NSView *) tableView: (NSTableView *)table viewForSectionIdentifier: (id)section
             inSection: (NSInteger)index
{
  NSTextField *label = AUTORELEASE([NSTextField new]);
  [label setStringValue: section];
  return label;
}
- (NSCollectionViewItem *) collectionView: (NSCollectionView *)view
                        itemForIdentifier: (id)identifier
                              atIndexPath: (NSIndexPath *)path
{
  NSCollectionViewItem *item = AUTORELEASE([NSCollectionViewItem new]);
  [item setView: AUTORELEASE([[NSView alloc] initWithFrame: NSMakeRect(0, 0, 40, 40)])];
  requests++;
  return item;
}
- (NSInteger) numberOfRowsInTableView: (NSTableView *)table
{
  return count;
}
@end

int main(void)
{
  START_SET("Diffable updates")
  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqual: NSInternalInconsistencyException])
      SKIP("No display available")
    else
      [localException raise];
  NS_ENDHANDLER
  NSRect bounds = NSMakeRect(0, 0, 320, 200);
  NSWindow *window = AUTORELEASE([[NSWindow alloc] initWithContentRect: bounds
    styleMask: NSTitledWindowMask backing: NSBackingStoreBuffered defer: NO]);
  NSScrollView *scroll = AUTORELEASE([[NSScrollView alloc] initWithFrame: bounds]);
  NSTableView *table = AUTORELEASE([[NSTableView alloc] initWithFrame: bounds]);
  ListProvider *provider = AUTORELEASE([ListProvider new]);
  NSDiffableDataSourceSnapshot *snapshot = AUTORELEASE([NSDiffableDataSourceSnapshot new]);
  NSArray *items = [NSArray arrayWithObjects: @"a", @"b", @"c", nil];

  [table addTableColumn: AUTORELEASE([[NSTableColumn alloc] initWithIdentifier: @"col"])];
  [table addTableColumn: AUTORELEASE([[NSTableColumn alloc] initWithIdentifier: @"other"])];
  [scroll setDocumentView: table];
  [window setContentView: scroll];
  NSTableViewDiffableDataSource *source = AUTORELEASE([[NSTableViewDiffableDataSource alloc]
    initWithTableView: table delegate: provider]);
  [snapshot appendSectionsWithIdentifiers: [NSArray arrayWithObjects: @"empty", @"a", nil]];
  [snapshot appendItemsWithIdentifiers: items];
  [source applySnapshot: snapshot animatingDifferences: NO];
  [window orderFront: nil];
  [window display];
  PASS([table numberOfRows] == 5 && [source rowForSectionIdentifier: @"empty"] == 0
       && [source rowForSectionIdentifier: @"a"] == 1
       && [source rowForItemIdentifier: @"a"] == 2,
       "Empty and nonempty sections have distinct header rows");
  NSView *header = [table viewAtColumn: 0 row: 1 makeIfNecessary: YES];
  PASS([source itemIdentifierForRow: 1] == nil
       && [[source sectionIdentifierForRow: 1] isEqual: @"a"]
       && [[(NSTextField *)header stringValue] isEqual: @"a"]
       && [table viewAtColumn: 1 row: 1 makeIfNecessary: YES] == nil
       && NSWidth([header frame]) == NSWidth([table rectOfRow: 1]),
       "Headers span the table and do not request a cell for each column");
  NSView *cell = [table viewAtColumn: 0 row: 2 makeIfNecessary: YES];
  NSTableRowView *row = [table rowViewAtRow: 2 makeIfNecessary: YES];
  [snapshot moveItemWithIdentifier: @"a" afterItemWithIdentifier: @"c"];
  NSUInteger notifications = provider->completions;
#if __has_feature(blocks)
  BLOCK_SCOPE NSUInteger finished = 0;
  [source applySnapshot: snapshot animatingDifferences: YES completion: ^{ finished++; }];
  PASS(finished == 0, "Visible move has a pending completion");
#else
  [source applySnapshot: snapshot animatingDifferences: YES];
#endif
  PASS(provider->completions == notifications, "Table delegate waits for visible changes");
  [[NSRunLoop currentRunLoop] runUntilDate: [NSDate dateWithTimeIntervalSinceNow: 0.45]];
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
  [source applySnapshot: snapshot animatingDifferences: YES completion: ^{ finished++; }];
  PASS(finished == 0, "Insertion and removal wait for the visible transition");
#else
  [source applySnapshot: snapshot animatingDifferences: YES];
#endif
  PASS([table rowForView: cell] == 3 && [table numberOfRows] == 5,
       "A mixed insertion and deletion shifts surviving views");
  [source applySnapshot: snapshot animatingDifferences: NO];
#if __has_feature(blocks)
  PASS(finished == 1, "An interrupting apply finishes the previous transition once");
#endif
  [window orderOut: nil];

  /* The public batch methods also work with a conventional data source. */
  provider->count = 3;
  [table setDataSource: provider];
  row = [table rowViewAtRow: 1 makeIfNecessary: YES];
  [table selectRowIndexes: [NSIndexSet indexSetWithIndex: 1] byExtendingSelection: NO];
  [table beginUpdates];
  [table removeRowsAtIndexes: [NSIndexSet indexSetWithIndex: 0] withAnimation: 0];
  [table insertRowsAtIndexes: [NSIndexSet indexSetWithIndex: 2] withAnimation: 0];
  [table moveRowAtIndex: 0 toIndex: 2];
  [table endUpdates];
  PASS([table rowViewAtRow: 2 makeIfNecessary: NO] == row && [table selectedRow] == 2,
       "Nested updates remap row views and selection exactly once");
  [table setDataSource: nil];

  NSCollectionView *collection = AUTORELEASE([[NSCollectionView alloc] initWithFrame: bounds]);
  NSCollectionViewGridLayout *grid = AUTORELEASE([NSCollectionViewGridLayout new]);
  [grid setMinimumItemSize: NSMakeSize(40, 40)];
  [grid setMaximumNumberOfColumns: 4];
  [collection setCollectionViewLayout: grid];
  [scroll setDocumentView: collection];
  NSCollectionViewDiffableDataSource *data = AUTORELEASE([[NSCollectionViewDiffableDataSource alloc]
    initWithCollectionView: collection delegate: provider]);
  [snapshot deleteAllItems];
  [snapshot appendSectionsWithIdentifiers: [NSArray arrayWithObject: @"one"]];
  [snapshot appendItemsWithIdentifiers: items];
  [data applySnapshot: snapshot animatingDifferences: NO];
  [window orderFront: nil];
  [window display];
  NSIndexPath *zero = [NSIndexPath indexPathForItem: 0 inSection: 0];
  NSIndexPath *two = [NSIndexPath indexPathForItem: 2 inSection: 0];
  NSCollectionViewItem *first = [collection itemAtIndexPath: zero];
  NSUInteger before = provider->requests;
  notifications = provider->completions;
  [snapshot moveItemWithIdentifier: @"a" afterItemWithIdentifier: @"c"];
#if __has_feature(blocks)
  finished = 0;
  [data applySnapshot: snapshot animatingDifferences: YES completionHandler: ^{ finished++; }];
  PASS(finished == 0, "Collection move waits for animation");
#else
  [data applySnapshot: snapshot animatingDifferences: YES];
#endif
  PASS(provider->completions == notifications, "Collection delegate waits for visible changes");
  [[NSRunLoop currentRunLoop] runUntilDate: [NSDate dateWithTimeIntervalSinceNow: 0.45]];
  PASS(provider->completions == notifications + 1,
       "Collection delegate receives one notification after the move");
#if __has_feature(blocks)
  PASS(finished == 1, "Collection move completes once");
#endif
  PASS([collection itemAtIndexPath: two] == first
       && [[collection indexPathForItem: first] isEqual: two]
       && provider->requests == before, "Collection move reuses the existing item");
  [snapshot deleteItemsWithIdentifiers: [NSArray arrayWithObject: @"b"]];
  [snapshot appendItemsWithIdentifiers: [NSArray arrayWithObject: @"d"]];
  [snapshot reloadItemsWithIdentifiers: [NSArray arrayWithObject: @"c"]];
  [data applySnapshot: snapshot animatingDifferences: YES];
  PASS(provider->requests == before + 2 && [[collection visibleItems] count] == 3
       && [collection itemAtIndexPath: [data indexPathForItemIdentifier: @"a"]] == first,
       "Only inserted and reloaded items need providers");
  [data applySnapshot: [data snapshot] animatingDifferences: YES];
  PASS(provider->requests == before + 2, "An unchanged snapshot reuses all collection items");
  snapshot = [data snapshot];
  [snapshot appendSectionsWithIdentifiers: [NSArray arrayWithObject: @"two"]];
  [snapshot appendItemsWithIdentifiers: [NSArray arrayWithObject: @"anchor"]];
  [snapshot moveItemWithIdentifier: @"a" beforeItemWithIdentifier: @"anchor"];
  [data applySnapshot: snapshot animatingDifferences: YES];
  NSIndexPath *moved = [NSIndexPath indexPathForItem: 0 inSection: 1];
  PASS([collection itemAtIndexPath: moved] == first
       && NSMinY([[first view] frame]) > NSMinY([[[collection itemAtIndexPath: zero] view] frame]),
       "A cross-section move updates geometry without replacing the item");
  [snapshot moveSectionWithIdentifier: @"two" beforeSectionWithIdentifier: @"one"];
  [data applySnapshot: snapshot animatingDifferences: YES];
  PASS([collection itemAtIndexPath: zero] == first
       && [[collection indexPathForItem: first] isEqual: zero],
       "Moving a section reindexes its existing items");
  [window orderOut: nil];
  [collection setDataSource: nil];
  [collection setPrefetchDataSource: nil];
  END_SET("Diffable updates")
  return 0;
}
