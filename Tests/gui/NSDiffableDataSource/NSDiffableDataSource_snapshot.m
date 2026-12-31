/*
  Test of NSDiffableDataSourceSnapshot

  Author: Gregory J. Casamento
  Date: January 2026

  Test for NSDiffableDataSource snapshot functionality in the GNUstep GUI Library.
*/
#include "Testing.h"

#include <Foundation/NSAutoreleasePool.h>
#include <Foundation/NSException.h>
#include <Foundation/NSString.h>
#include <Foundation/NSArray.h>
#include <AppKit/NSDiffableDataSource.h>

int main()
{
  START_SET("NSDiffableDataSourceSnapshot basic functionality")
    
    // Test 1: Create empty snapshot
    NSDiffableDataSourceSnapshot *snapshot = [[NSDiffableDataSourceSnapshot alloc] init];
    PASS(snapshot != nil, "Empty snapshot creation");
    
    PASS([snapshot numberOfSections] == 0, "Empty snapshot has no sections");
    PASS([snapshot numberOfItems] == 0, "Empty snapshot has no items");
    PASS([[snapshot sectionIdentifiers] count] == 0, "Empty snapshot section identifiers");
    PASS([[snapshot itemIdentifiers] count] == 0, "Empty snapshot item identifiers");
    
    // Test 2: Add sections
    NSArray *sections = [NSArray arrayWithObjects:@"Section1", @"Section2", @"Section3", nil];
    [snapshot appendSectionsWithIdentifiers: sections];
    
    PASS([snapshot numberOfSections] == 3, "Snapshot has 3 sections after append");
    PASS([[snapshot sectionIdentifiers] isEqualToArray: sections], "Section identifiers match");
    PASS([snapshot numberOfItems] == 0, "No items after adding sections");
    
    // Test 3: Add items to sections
    NSArray *items1 = [NSArray arrayWithObjects:@"Item1", @"Item2", nil];
    NSArray *items2 = [NSArray arrayWithObjects:@"Item3", @"Item4", @"Item5", nil];
    
    [snapshot appendItemsWithIdentifiers: items1 intoSectionWithIdentifier: @"Section1"];
    [snapshot appendItemsWithIdentifiers: items2 intoSectionWithIdentifier: @"Section2"];
    
    PASS([snapshot numberOfItems] == 5, "Snapshot has 5 items total");
    
    NSArray *section1Items = [snapshot itemIdentifiersInSectionWithIdentifier: @"Section1"];
    NSArray *section2Items = [snapshot itemIdentifiersInSectionWithIdentifier: @"Section2"];
    NSArray *section3Items = [snapshot itemIdentifiersInSectionWithIdentifier: @"Section3"];
    
    PASS([section1Items isEqualToArray: items1], "Section1 has correct items");
    PASS([section2Items isEqualToArray: items2], "Section2 has correct items");
    PASS([section3Items count] == 0, "Section3 is empty");
    
    // Test 4: Insert sections
    NSArray *newSections = [NSArray arrayWithObjects:@"InsertedSection", nil];
    [snapshot insertSectionsWithIdentifiers: newSections beforeSectionWithIdentifier: @"Section2"];
    
    NSArray *expectedSections = [NSArray arrayWithObjects:@"Section1", @"InsertedSection", @"Section2", @"Section3", nil];
    PASS([[snapshot sectionIdentifiers] isEqualToArray: expectedSections], "Section insertion order correct");
    PASS([snapshot numberOfSections] == 4, "Section count after insertion");
    
    // Test 5: Insert items
    NSArray *insertedItems = [NSArray arrayWithObjects:@"InsertedItem", nil];
    [snapshot insertItemsWithIdentifiers: insertedItems beforeItemWithIdentifier: @"Item2"];
    
    NSArray *updatedSection1Items = [snapshot itemIdentifiersInSectionWithIdentifier: @"Section1"];
    NSArray *expectedSection1Items = [NSArray arrayWithObjects:@"Item1", @"InsertedItem", @"Item2", nil];
    PASS([updatedSection1Items isEqualToArray: expectedSection1Items], "Item insertion in section");
    
    // Test 6: Delete items
    [snapshot deleteItemsWithIdentifiers: [NSArray arrayWithObjects:@"Item3", nil]];
    NSArray *updatedSection2Items = [snapshot itemIdentifiersInSectionWithIdentifier: @"Section2"];
    NSArray *expectedSection2ItemsAfterDelete = [NSArray arrayWithObjects:@"Item4", @"Item5", nil];
    PASS([updatedSection2Items isEqualToArray: expectedSection2ItemsAfterDelete], "Item deletion from section");
    PASS([snapshot numberOfItems] == 5, "Item count after deletion");
    
    // Test 7: Delete sections
    [snapshot deleteSectionsWithIdentifiers: [NSArray arrayWithObjects:@"InsertedSection", nil]];
    NSArray *sectionsAfterDelete = [NSArray arrayWithObjects:@"Section1", @"Section2", @"Section3", nil];
    PASS([[snapshot sectionIdentifiers] isEqualToArray: sectionsAfterDelete], "Section deletion");
    PASS([snapshot numberOfSections] == 3, "Section count after deletion");
    
    // Test 8: Copy snapshot
    NSDiffableDataSourceSnapshot *copiedSnapshot = [snapshot copy];
    PASS(copiedSnapshot != snapshot, "Copied snapshot is different object");
    PASS([[copiedSnapshot sectionIdentifiers] isEqualToArray: [snapshot sectionIdentifiers]], "Copied snapshot has same sections");
    PASS([[copiedSnapshot itemIdentifiers] isEqualToArray: [snapshot itemIdentifiers]], "Copied snapshot has same items");
    
    // Test 9: Move sections
    [snapshot moveSectionWithIdentifier: @"Section3" beforeSectionWithIdentifier: @"Section1"];
    NSArray *sectionsAfterMove = [NSArray arrayWithObjects:@"Section3", @"Section1", @"Section2", nil];
    PASS([[snapshot sectionIdentifiers] isEqualToArray: sectionsAfterMove], "Section move operation");

    // Test 10: Move items
    [snapshot moveItemWithIdentifier: @"Item5" beforeItemWithIdentifier: @"Item1"];
    NSArray *section3ItemsAfterMove = [snapshot itemIdentifiersInSectionWithIdentifier: @"Section3"];
    NSArray *section1ItemsAfterMove = [snapshot itemIdentifiersInSectionWithIdentifier: @"Section1"];
    NSArray *section2ItemsAfterMove = [snapshot itemIdentifiersInSectionWithIdentifier: @"Section2"];
    NSArray *expectedSection1ItemsAfterMove = [NSArray arrayWithObjects: @"Item5", @"Item1", @"InsertedItem", @"Item2", nil];
    NSArray *expectedSection2ItemsAfterMove = [NSArray arrayWithObject: @"Item4"];
    PASS([section3ItemsAfterMove count] == 0, "Section move does not move items between sections");
    PASS([section1ItemsAfterMove isEqualToArray: expectedSection1ItemsAfterMove], "Item moved into destination section before item");
    PASS([section2ItemsAfterMove isEqualToArray: expectedSection2ItemsAfterMove], "Item removed from original section after move");

    [snapshot moveItemWithIdentifier: @"Item5" afterItemWithIdentifier: @"Item2"];
    NSArray *section1ItemsAfterSecondMove = [snapshot itemIdentifiersInSectionWithIdentifier: @"Section1"];
    NSArray *expectedSection1ItemsAfterSecondMove = [NSArray arrayWithObjects: @"Item1", @"InsertedItem", @"Item2", @"Item5", nil];
    PASS([section1ItemsAfterSecondMove isEqualToArray: expectedSection1ItemsAfterSecondMove], "Item moved after destination item");

    // Test 11: Duplicate identifiers are rejected
    NS_DURING
      [snapshot appendItemsWithIdentifiers: [NSArray arrayWithObject: @"Item1"]
		      intoSectionWithIdentifier: @"Section1"];
      PASS(NO, "Duplicate item identifier raises exception");
    NS_HANDLER
      PASS([[localException name] isEqualToString: NSInvalidArgumentException], "Duplicate item identifier raises invalid argument");
    NS_ENDHANDLER

    PASS([snapshot numberOfItemsInSection: @"Section1"] == 4,
         "Section counts reflect cross-section moves");
    PASS([snapshot indexOfSectionIdentifier: @"Section1"] == 1,
         "Section indexes include empty sections");
    PASS([snapshot indexOfItemIdentifier: @"Item4"] == 4,
         "Item indexes use snapshot order across sections");
    PASS([[snapshot sectionIdentifierForSectionContainingItemIdentifier: @"Item5"]
           isEqual: @"Section1"], "Moved item reports its new section");
    PASS([snapshot indexOfItemIdentifier: @"missing"] == NSNotFound
         && [snapshot indexOfSectionIdentifier: @"missing"] == NSNotFound
         && [snapshot sectionIdentifierForSectionContainingItemIdentifier: @"missing"] == nil,
         "Unknown identifiers have no position or containing section");

    NSArray *batch = [NSArray arrayWithObjects: @"new", @"Section1", nil];
    PASS_EXCEPTION([snapshot appendSectionsWithIdentifiers: batch],
                   NSInvalidArgumentException, "Reject duplicate sections");
    PASS([snapshot numberOfSections] == 3, "Invalid batch leaves no partial sections");
    PASS_EXCEPTION([snapshot insertItemsWithIdentifiers: newSections
                                   afterItemWithIdentifier: @"missing"],
                   NSInvalidArgumentException, "Missing insertion target raises");
    PASS_EXCEPTION([snapshot appendItemsWithIdentifiers: newSections
                              intoSectionWithIdentifier: @"missing"],
                   NSInvalidArgumentException, "Appending cannot invent a section");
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
           isEqual: items1], "Implicit append uses the last section after reset");
    PASS([copiedSnapshot numberOfItems] == 5, "Reset leaves other copies intact");

    [snapshot release];
    [copiedSnapshot release];
    
  END_SET("NSDiffableDataSourceSnapshot basic functionality")
  
  return 0;
}
