/*
  Test of NSDiffableDataSourceSnapshot

  Author: Gregory J. Casamento
  Date: January 2026

  Test for NSDiffableDataSource snapshot functionality in GNUstep GUI.
*/
#include "Testing.h"

#include <Foundation/NSAutoreleasePool.h>
#include <Foundation/NSException.h>
#include <Foundation/NSString.h>
#include <Foundation/NSArray.h>
#include <AppKit/NSDiffableDataSource.h>

int
main(void)
{
  NSDiffableDataSourceSnapshot *snapshot;
  NSArray *sections;
  NSArray *items1;
  NSArray *items2;
  NSArray *section1Items;
  NSArray *section2Items;
  NSArray *section3Items;
  NSArray *newSections;
  NSArray *expected;
  NSArray *insertedItems;
  NSDiffableDataSourceSnapshot *copiedSnapshot;
  NSArray *sectionsAfterMove;
  NSArray *batch;

  START_SET("NSDiffableDataSourceSnapshot basic functionality")

  snapshot = [[NSDiffableDataSourceSnapshot alloc] init];
  PASS(snapshot != nil, "Empty snapshot creation");

  PASS([snapshot numberOfSections] == 0, "Empty snapshot has no sections");
  PASS([snapshot numberOfItems] == 0, "Empty snapshot has no items");
  PASS([[snapshot sectionIdentifiers] count] == 0,
       "Empty snapshot section identifiers");
  PASS([[snapshot itemIdentifiers] count] == 0,
       "Empty snapshot item identifiers");

  sections =
    [NSArray arrayWithObjects: @"Section1", @"Section2", @"Section3", nil];
  [snapshot appendSectionsWithIdentifiers: sections];

  PASS([snapshot numberOfSections] == 3,
       "Snapshot has 3 sections after append");
  PASS([[snapshot sectionIdentifiers] isEqualToArray: sections],
       "Section identifiers match");
  PASS([snapshot numberOfItems] == 0, "No items after adding sections");

  items1 = [NSArray arrayWithObjects: @"Item1", @"Item2", nil];
  items2 =
    [NSArray arrayWithObjects: @"Item3", @"Item4", @"Item5", nil];

  [snapshot appendItemsWithIdentifiers: items1
    intoSectionWithIdentifier: @"Section1"];
  [snapshot appendItemsWithIdentifiers: items2
    intoSectionWithIdentifier: @"Section2"];

  PASS([snapshot numberOfItems] == 5, "Snapshot has 5 items total");

  section1Items =
    [snapshot itemIdentifiersInSectionWithIdentifier: @"Section1"];
  section2Items =
    [snapshot itemIdentifiersInSectionWithIdentifier: @"Section2"];
  section3Items =
    [snapshot itemIdentifiersInSectionWithIdentifier: @"Section3"];

  PASS([section1Items isEqualToArray: items1], "Section1 has correct items");
  PASS([section2Items isEqualToArray: items2], "Section2 has correct items");
  PASS([section3Items count] == 0, "Section3 is empty");

  newSections = [NSArray arrayWithObject: @"InsertedSection"];
  [snapshot insertSectionsWithIdentifiers: newSections
    beforeSectionWithIdentifier: @"Section2"];

  expected =
    [NSArray arrayWithObjects:
      @"Section1", @"InsertedSection", @"Section2", @"Section3", nil];
  PASS([[snapshot sectionIdentifiers] isEqualToArray: expected],
       "Section insertion order correct");
  PASS([snapshot numberOfSections] == 4, "Section count after insertion");

  insertedItems = [NSArray arrayWithObject: @"InsertedItem"];
  [snapshot insertItemsWithIdentifiers: insertedItems
    beforeItemWithIdentifier: @"Item2"];

  section1Items =
    [snapshot itemIdentifiersInSectionWithIdentifier: @"Section1"];
  expected =
    [NSArray arrayWithObjects: @"Item1", @"InsertedItem", @"Item2", nil];
  PASS([section1Items isEqualToArray: expected],
       "Item insertion in section");

  [snapshot deleteItemsWithIdentifiers:
    [NSArray arrayWithObject: @"Item3"]];
  section2Items =
    [snapshot itemIdentifiersInSectionWithIdentifier: @"Section2"];
  expected = [NSArray arrayWithObjects: @"Item4", @"Item5", nil];
  PASS([section2Items isEqualToArray: expected],
       "Item deletion from section");
  PASS([snapshot numberOfItems] == 5, "Item count after deletion");

  [snapshot deleteSectionsWithIdentifiers:
    [NSArray arrayWithObject: @"InsertedSection"]];
  PASS([[snapshot sectionIdentifiers] isEqualToArray: sections],
       "Section deletion");
  PASS([snapshot numberOfSections] == 3, "Section count after deletion");

  copiedSnapshot = [snapshot copy];
  PASS(copiedSnapshot != snapshot, "Copied snapshot is different object");
  PASS([[copiedSnapshot sectionIdentifiers]
    isEqualToArray: [snapshot sectionIdentifiers]],
       "Copied snapshot has same sections");
  PASS([[copiedSnapshot itemIdentifiers]
    isEqualToArray: [snapshot itemIdentifiers]],
       "Copied snapshot has same items");

  [snapshot moveSectionWithIdentifier: @"Section3"
    beforeSectionWithIdentifier: @"Section1"];
  sectionsAfterMove =
    [NSArray arrayWithObjects: @"Section3", @"Section1", @"Section2", nil];
  PASS([[snapshot sectionIdentifiers] isEqualToArray: sectionsAfterMove],
       "Section move operation");

  [snapshot moveItemWithIdentifier: @"Item5"
    beforeItemWithIdentifier: @"Item1"];
  section3Items =
    [snapshot itemIdentifiersInSectionWithIdentifier: @"Section3"];
  section1Items =
    [snapshot itemIdentifiersInSectionWithIdentifier: @"Section1"];
  section2Items =
    [snapshot itemIdentifiersInSectionWithIdentifier: @"Section2"];
  expected =
    [NSArray arrayWithObjects:
      @"Item5", @"Item1", @"InsertedItem", @"Item2", nil];
  PASS([section3Items count] == 0,
       "Section move does not move items between sections");
  PASS([section1Items isEqualToArray: expected],
       "Item moved into destination section before item");
  PASS([section2Items isEqualToArray: [NSArray arrayWithObject: @"Item4"]],
       "Item removed from original section after move");

  [snapshot moveItemWithIdentifier: @"Item5"
    afterItemWithIdentifier: @"Item2"];
  section1Items =
    [snapshot itemIdentifiersInSectionWithIdentifier: @"Section1"];
  expected =
    [NSArray arrayWithObjects:
      @"Item1", @"InsertedItem", @"Item2", @"Item5", nil];
  PASS([section1Items isEqualToArray: expected],
       "Item moved after destination item");

  PASS_EXCEPTION([snapshot appendItemsWithIdentifiers:
                    [NSArray arrayWithObject: @"Item1"]
                    intoSectionWithIdentifier: @"Section1"],
                 NSInvalidArgumentException, "Duplicate item is rejected");

  PASS([snapshot numberOfItemsInSection: @"Section1"] == 4,
       "Section counts reflect cross-section moves");
  PASS([snapshot indexOfSectionIdentifier: @"Section1"] == 1,
       "Section indexes include empty sections");
  PASS([snapshot indexOfItemIdentifier: @"Item4"] == 4,
       "Item indexes use snapshot order across sections");
  PASS([[snapshot sectionIdentifierForSectionContainingItemIdentifier:
    @"Item5"]
         isEqual: @"Section1"], "Moved item reports its new section");
  PASS([snapshot indexOfItemIdentifier: @"missing"] == NSNotFound
       && [snapshot indexOfSectionIdentifier: @"missing"] == NSNotFound
       && [snapshot sectionIdentifierForSectionContainingItemIdentifier:
         @"missing"] == nil,
       "Unknown identifiers have no position or containing section");

  batch = [NSArray arrayWithObjects: @"new", @"Section1", nil];
  PASS_EXCEPTION([snapshot appendSectionsWithIdentifiers: batch],
                 NSInvalidArgumentException, "Reject duplicate sections");
  PASS([snapshot numberOfSections] == 3,
       "Invalid batch leaves no partial sections");
  PASS_EXCEPTION([snapshot insertItemsWithIdentifiers: newSections
                                 afterItemWithIdentifier: @"missing"],
                 NSInvalidArgumentException,
                   "Missing insertion target raises");
  PASS_EXCEPTION([snapshot appendItemsWithIdentifiers: newSections
                            intoSectionWithIdentifier: @"missing"],
                 NSInvalidArgumentException,
                   "Appending cannot invent a section");
  [snapshot reloadItemsWithIdentifiers: items1];
  [snapshot reloadSectionsWithIdentifiers: sections];
  [snapshot deleteAllItems];
  PASS([snapshot numberOfSections] == 0 && [snapshot numberOfItems] == 0,
       "Deleting all items resets the snapshot");
  PASS_EXCEPTION([snapshot appendItemsWithIdentifiers: items1],
                 NSInvalidArgumentException, "Appending requires a section");
  [snapshot appendSectionsWithIdentifiers: sections];
  [snapshot appendItemsWithIdentifiers: items1];
  PASS([[snapshot itemIdentifiersInSectionWithIdentifier: @"Section3"]
         isEqual: items1],
           "Implicit append uses the last section after reset");
  PASS([copiedSnapshot numberOfItems] == 5,
       "Reset leaves other copies intact");

  RELEASE(snapshot);
  RELEASE(copiedSnapshot);

  END_SET("NSDiffableDataSourceSnapshot basic functionality")

  return 0;
}
