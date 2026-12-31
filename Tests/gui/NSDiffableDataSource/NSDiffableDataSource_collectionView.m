/*
  Test of NSDiffableDataSource with NSCollectionView

  Author: Gregory J. Casamento
  Date: January 2026

  Test for NSDiffableDataSource integration with NSCollectionView.
*/
#include "Testing.h"

#include <Foundation/NSAutoreleasePool.h>
#include <Foundation/NSException.h>
#include <Foundation/NSString.h>
#include <Foundation/NSArray.h>
#include <Foundation/NSIndexPath.h>
#include <Foundation/NSSet.h>
#include <Foundation/NSIndexSet.h>
#include <AppKit/AppKitExceptions.h>
#include <AppKit/NSApplication.h>
#include <AppKit/NSTableRowView.h>
#include <AppKit/NSCollectionView.h>
#include <AppKit/NSCollectionViewLayout.h>
#include <AppKit/NSCollectionViewGridLayout.h>
#include <AppKit/NSDiffableDataSource.h>
#include <AppKit/NSTableView.h>
#include <AppKit/NSTableColumn.h>
#include <AppKit/NSView.h>

int
main(void)
{
  NSRect frame;
  NSCollectionView *collectionView;
  NSCollectionViewGridLayout *layout;
  NSCollectionViewDiffableDataSource *dataSource;
  NSDiffableDataSourceSnapshot *snapshot;
  NSDiffableDataSourceSnapshot *retrievedSnapshot;
  NSArray *expectedItems;
  NSDiffableDataSourceSnapshot *updatedSnapshot;
  NSTableView *tableView;
  NSTableColumn *column;
  NSTableViewDiffableDataSource *tableDataSource;
  NSIndexPath *shortPath;
  NSIndexPath *first;
#if __has_feature(blocks)
  NSTableRowView *customRow;
  NSTableViewDiffableDataSourceRowProvider rowProvider;
#endif

  START_SET("NSDiffableDataSource with NSCollectionView")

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

  frame = NSMakeRect(0, 0, 400, 300);
  collectionView = [[NSCollectionView alloc] initWithFrame: frame];
  PASS(collectionView != nil, "Collection view creation");

  layout = [[NSCollectionViewGridLayout alloc] init];
  [layout setMaximumNumberOfRows: 3];
  [layout setMaximumNumberOfColumns: 3];
  [collectionView setCollectionViewLayout: layout];
  RELEASE(layout);

  dataSource =
    [[NSCollectionViewDiffableDataSource alloc]
    initWithCollectionView: collectionView itemProvider: NULL];
  PASS(dataSource != nil, "Data source creation");

  PASS([collectionView dataSource] == dataSource,
       "Collection view uses the new data source");

  snapshot = [[NSDiffableDataSourceSnapshot alloc] init];

  // Add sections
  [snapshot appendSectionsWithIdentifiers:
    [NSArray arrayWithObjects: @"Section1", @"Section2", nil]];

  // Add items
  [snapshot appendItemsWithIdentifiers:
    [NSArray arrayWithObjects: @"Item1", @"Item2", nil]
    intoSectionWithIdentifier: @"Section1"];
  [snapshot appendItemsWithIdentifiers:
    [NSArray arrayWithObjects: @"Item3", @"Item4", @"Item5", nil]
    intoSectionWithIdentifier: @"Section2"];

  [dataSource applySnapshot: snapshot animatingDifferences: NO];

  PASS([dataSource numberOfSectionsInCollectionView: collectionView] == 2,
       "Number of sections matches applied snapshot");
  PASS([dataSource collectionView: collectionView
    numberOfItemsInSection: 0] == 2,
       "First section item count matches applied snapshot");
  PASS([dataSource collectionView: collectionView
    numberOfItemsInSection: 1] == 3,
       "Second section item count matches applied snapshot");

  retrievedSnapshot = [dataSource snapshot];
  PASS(retrievedSnapshot != nil, "Can retrieve snapshot from data source");
  PASS([retrievedSnapshot numberOfSections] == 2,
       "Retrieved snapshot preserves section count");
  PASS([retrievedSnapshot numberOfItems] == 5,
       "Retrieved snapshot preserves item count");
  expectedItems =
    [NSArray arrayWithObjects:
      @"Item1", @"Item2", @"Item3", @"Item4", @"Item5", nil];
  PASS([[retrievedSnapshot itemIdentifiers] isEqualToArray: expectedItems],
        "Retrieved snapshot preserves item order");
  PASS([[dataSource indexPathForItemIdentifier: @"Item4"] isEqual:
          [NSIndexPath indexPathForItem: 1 inSection: 1]],
            "Identifier lookup returns index path");
  PASS([[dataSource itemIdentifierForIndexPath:
          [NSIndexPath indexPathForItem: 0 inSection: 1]] isEqual: @"Item3"],
        "Index path lookup returns identifier");

  updatedSnapshot = [dataSource snapshot];
  if (updatedSnapshot != nil)
    {
      [updatedSnapshot appendItemsWithIdentifiers:
        [NSArray arrayWithObjects: @"Item6", nil]
        intoSectionWithIdentifier: @"Section2"];
      [dataSource applySnapshot: updatedSnapshot animatingDifferences: NO];
      PASS([dataSource collectionView: collectionView
        numberOfItemsInSection: 1] == 4,
           "Snapshot update changes item count");
      PASS([[dataSource itemIdentifierForIndexPath:
              [NSIndexPath indexPathForItem: 3 inSection: 1]] isEqual:
                @"Item6"],
            "Snapshot update preserves new item identifier");
    }
  else
    {
      PASS(NO, "Could not retrieve snapshot for update");
    }

  tableView = [[NSTableView alloc] initWithFrame: frame];
  column = [[NSTableColumn alloc] initWithIdentifier: @"column"];
  [tableView setUsesAlternatingRowBackgroundColors: YES];
  [tableView addTableColumn: column];
  RELEASE(column);

  tableDataSource =
    [[NSTableViewDiffableDataSource alloc] initWithTableView: tableView
                                                cellProvider: NULL];
  [tableDataSource applySnapshot: snapshot animatingDifferences: NO];

  PASS([tableDataSource numberOfRowsInTableView: tableView] == 5,
       "Table row count matches applied snapshot");
  PASS([[tableDataSource itemIdentifierForRow: 3] isEqual: @"Item4"],
       "Table row lookup returns identifier");
  PASS([tableDataSource rowForItemIdentifier: @"Item5"] == 4,
       "Table identifier lookup returns row");
  PASS([[tableDataSource sectionIdentifierForRow: 3] isEqual: @"Section2"],
       "Table row maps to section identifier");
  PASS([tableDataSource rowForSectionIdentifier: @"Section2"] == 2,
       "Table section maps to first row");

  shortPath = [NSIndexPath indexPathWithIndex: 0];
  PASS([dataSource itemIdentifierForIndexPath: shortPath] == nil
       && [tableDataSource itemIdentifierForIndexPath: shortPath] == nil
       && [tableDataSource itemIdentifierForIndexPath: nil] == nil,
       "Incomplete paths never resolve to the first item");
#if __has_feature(blocks)
  customRow = AUTORELEASE([[NSTableRowView alloc] init]);
  rowProvider =
    ^NSTableRowView *(NSTableView *view, NSInteger row, id identifier) {
      return [identifier isEqual: @"Item1"] ? customRow : nil;
    };
  [tableDataSource setRowViewProvider: rowProvider];
  PASS([tableView rowViewAtRow: 0 makeIfNecessary: YES] == customRow,
       "The table requests the row view from its diffable provider");
#endif
  PASS([tableView rowViewAtRow: 0 makeIfNecessary: YES] != nil,
       "A diffable table uses view-based rows without a registered nib");

  first = [NSIndexPath indexPathForItem: 0 inSection: 0];
  PASS([collectionView itemAtIndexPath: first] != nil,
       "The collection contains an item before reset");
  [collectionView setSelectable: YES];
  [collectionView setSelectionIndexPaths: [NSSet setWithObject: first]];
  [tableView selectRowIndexes: [NSIndexSet indexSetWithIndex: 0]
         byExtendingSelection: NO];
  [snapshot moveItemWithIdentifier: @"Item1" afterItemWithIdentifier: @"Item3"];
  [dataSource applySnapshot: snapshot animatingDifferences: YES];
  [tableDataSource applySnapshot: snapshot animatingDifferences: YES];
  PASS([tableView selectedRow] == 2, "Table selection follows the moved item");
  PASS([[collectionView selectionIndexPaths] containsObject:
         [NSIndexPath indexPathForItem: 1 inSection: 1]],
       "Collection selection follows the item into another section");
  [snapshot deleteAllItems];
  [dataSource applySnapshot: snapshot animatingDifferences: NO];
  [tableDataSource applySnapshot: snapshot animatingDifferences: YES
    completion: NULL];
  PASS([collectionView itemAtIndexPath: first] == nil
       && [dataSource indexPathForItemIdentifier: @"Item1"] == nil,
       "Empty snapshot clears displayed items and identifier lookup");
  PASS([tableView numberOfRows] == 0
       && [tableDataSource rowForItemIdentifier: @"Item1"] == NSNotFound,
       "Animated reset removes all table rows");

  PASS([[collectionView selectionIndexPaths] count] == 0
       && [tableView selectedRow] == -1, "Deleted items leave no selection");

  RELEASE(snapshot);
  RELEASE(dataSource);
  RELEASE(tableDataSource);
  RELEASE(tableView);
  RELEASE(collectionView);

  END_SET("NSDiffableDataSource with NSCollectionView")

  return 0;
}
