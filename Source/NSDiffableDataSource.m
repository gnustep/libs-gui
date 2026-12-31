/** <title>NSDiffableDataSource</title>

   Diffable data source helpers for collection and table views.

   Author: Gregory Casamento <greg.casamento@gmail.com>
   Copyright (C) 2026 Free Software Foundation, Inc.

   This file is part of the GNUstep GUI Library.

   This library is free software; you can redistribute it and/or
   modify it under the terms of the GNU Lesser General Public
   License as published by the Free Software Foundation; either
   version 2 of the License, or (at your option) any later version.

   This library is distributed in the hope that it will be useful,
   but WITHOUT ANY WARRANTY; without even the implied warranty of
   MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
   Lesser General Public License for more details.

   You should have received a copy of the GNU Lesser General Public
   License along with this library; see the file COPYING.LIB.
   If not, see <http://www.gnu.org/licenses/> or write to the
   Free Software Foundation, 51 Franklin Street, Fifth Floor,
   Boston, MA 02110-1301, USA.
*/

#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSIndexPath.h>
#import <Foundation/NSIndexSet.h>
#import <Foundation/NSException.h>
#import <Foundation/NSSet.h>
#import <Foundation/NSValue.h>
#import <GNUstepBase/GSBlocks.h>

#import "AppKit/NSCollectionView.h"
#import "AppKit/NSCollectionViewItem.h"
#import "AppKit/NSDiffableDataSource.h"
#import "AppKit/NSTableColumn.h"
#import "AppKit/NSTableRowView.h"
#import "AppKit/NSTableView.h"
#import "AppKit/NSTextField.h"
#import "AppKit/NSColor.h"

#import "GSGuiPrivate.h"
#import "GSFastEnumeration.h"

@interface NSDiffableDataSourceSnapshot (GSDiffablePrivate)
- (void) _validateNewItemIdentifiers: (NSArray *)itemIdentifiers;
- (NSSet *) _gsReloadedSections;
- (NSSet *) _gsReloadedItems;
@end

static id
GSDiffableSectionForRowInSnapshot(NSDiffableDataSourceSnapshot *snapshot,
				  NSInteger row)
{
  NSArray *sections = [snapshot sectionIdentifiers];
  NSInteger runningTotal = 0;

  FOR_IN(id, section, sections)
    {
      NSInteger itemCount =
	[snapshot numberOfItemsInSection: section];

      if (row >= runningTotal && row < runningTotal + itemCount)
	{
	  return section;
	}
      runningTotal += itemCount;
    }
  END_FOR_IN(sections);

  return nil;
}

static NSInteger
GSDiffableRowForSectionInSnapshot(NSDiffableDataSourceSnapshot *snapshot,
				  id sectionIdentifier)
{
  NSArray *sections = [snapshot sectionIdentifiers];
  NSInteger runningTotal = 0;

  FOR_IN(id, section, sections)
    {
      if ([section isEqual: sectionIdentifier])
	{
	  return [snapshot numberOfItemsInSection: section] ? runningTotal : NSNotFound;
	}
      runningTotal +=
	[snapshot numberOfItemsInSection: section];
    }
  END_FOR_IN(sections);

  return NSNotFound;
}

@implementation NSDiffableDataSourceSnapshot

- (void) _raiseInvalidArgument: (NSString *)reason
{
  [NSException raise: NSInvalidArgumentException format: @"%@", reason];
}

- (NSSet *) _gsReloadedSections
{
  return _reloadedSections;
}

- (NSSet *) _gsReloadedItems
{
  return _reloadedItems;
}

- (id) init
{
  self = [super init];
  if (self != nil)
    {
      _sections = [[NSMutableArray alloc] init];
      _itemsBySection = [[NSMutableDictionary alloc] init];
      _reloadedSections = [[NSMutableSet alloc] init];
      _reloadedItems = [[NSMutableSet alloc] init];
    }
  return self;
}

- (void) dealloc
{
  DESTROY(_sections);
  DESTROY(_itemsBySection);
  DESTROY(_reloadedSections);
  DESTROY(_reloadedItems);
  [super dealloc];
}

- (id) copyWithZone: (NSZone *)zone
{
  NSDiffableDataSourceSnapshot	*copy;
  NSMutableDictionary 		*copiedItems;
  NSMutableArray 		*copiedSections;
  NSEnumerator 			*sectionEnumerator;
  id 				section;

  copy = [[[self class] allocWithZone: zone] init];
  copiedItems = [NSMutableDictionary dictionaryWithCapacity:
    [_itemsBySection count]];
  copiedSections = AUTORELEASE([_sections mutableCopy]);
  sectionEnumerator = [copiedSections objectEnumerator];

  while ((section = [sectionEnumerator nextObject]) != nil)
    {
      NSArray *items = [_itemsBySection objectForKey: section];

      if (items != nil)
	{
	  NSMutableArray *sectionItems = [items mutableCopy];
	  [copiedItems setObject: sectionItems forKey: section];
	  RELEASE(sectionItems);
	}
    }

  // These are already copied above, simply assign...
  ASSIGN(copy->_sections, copiedSections);
  ASSIGN(copy->_itemsBySection, copiedItems);
  ASSIGN(copy->_reloadedSections, AUTORELEASE([_reloadedSections mutableCopy]));
  ASSIGN(copy->_reloadedItems, AUTORELEASE([_reloadedItems mutableCopy]));

  return copy;
}

- (id) mutableCopyWithZone: (NSZone *)zone
{
  return [self copyWithZone: zone];
}

- (NSArray *) sectionIdentifiers
{
  if (_sections == nil)
    {
      return [NSArray array];
    }

  return AUTORELEASE([_sections copy]);
}

- (NSArray *) itemIdentifiers
{
  NSMutableArray *result = [NSMutableArray array];

  FOR_IN(id, section, _sections)
    {
      NSArray *items = [_itemsBySection objectForKey: section];
      if (items != nil)
	{
	  [result addObjectsFromArray: items];
	}
    }
  END_FOR_IN(_sections);

  return AUTORELEASE([result copy]);
}

- (NSArray *) itemIdentifiersInSectionWithIdentifier: (id)sectionIdentifier
{

  NSArray *items = [_itemsBySection objectForKey: sectionIdentifier];

  if (items == nil)
    {
      return [NSArray array];
    }

  return AUTORELEASE([items copy]);
}

- (NSInteger) numberOfSections
{
  if (_sections == nil)
    {
      return 0;
    }

  return [_sections count];
}

- (NSInteger) numberOfItems
{
  NSInteger count = 0;

  FOR_IN(id, section, _sections)
    {
      NSArray *items = [_itemsBySection objectForKey: section];
      count += [items count];
    }
  END_FOR_IN(_sections);

  return count;
}

- (NSInteger) numberOfItemsInSection: (id)sectionIdentifier
{
  return [[_itemsBySection objectForKey: sectionIdentifier] count];
}

- (NSInteger) indexOfSectionIdentifier: (id)sectionIdentifier
{
  return [_sections indexOfObject: sectionIdentifier];
}

- (NSInteger) indexOfItemIdentifier: (id)itemIdentifier
{
  NSInteger offset = 0;

  FOR_IN(id, section, _sections)
    {
      NSArray *items = [_itemsBySection objectForKey: section];
      NSUInteger index = [items indexOfObject: itemIdentifier];

      if (index != NSNotFound)
        {
          return offset + index;
        }
      offset += [items count];
    }
  END_FOR_IN(_sections);
  return NSNotFound;
}

- (void) deleteAllItems
{
  [_sections removeAllObjects];
  [_itemsBySection removeAllObjects];
  [_reloadedItems removeAllObjects];
  [_reloadedSections removeAllObjects];
}

- (void) _insertSections: (NSArray *)identifiers atIndex: (NSUInteger)index
{
  NSMutableSet *seen = [NSMutableSet set];

  /* Check the entire batch before changing the snapshot. */
  FOR_IN(id, section, identifiers)
    {
      if ([_itemsBySection objectForKey: section] || [seen containsObject: section])
        {
          [self _raiseInvalidArgument:
            [NSString stringWithFormat: @"Section identifier %@ already exists", section]];
        }
      [seen addObject: section];
    }
  END_FOR_IN(identifiers);

  FOR_IN(id, section, identifiers)
    {
      [_sections insertObject: section atIndex: index++];
      [_itemsBySection setObject: [NSMutableArray array] forKey: section];
    }
  END_FOR_IN(identifiers);
}

- (void) appendSectionsWithIdentifiers: (NSArray *)sectionIdentifiers
{
  [self _insertSections: sectionIdentifiers atIndex: [_sections count]];
}

- (NSUInteger) _requiredSectionIndex: (id)sectionIdentifier
{
  NSUInteger index = [_sections indexOfObject: sectionIdentifier];

  if (index == NSNotFound)
    {
      [self _raiseInvalidArgument: @"Section identifier is not in the snapshot"];
    }
  return index;
}

- (void) insertSectionsWithIdentifiers: (NSArray *)sectionIdentifiers
          beforeSectionWithIdentifier: (id)sectionIdentifier
{
  [self _insertSections: sectionIdentifiers
                atIndex: [self _requiredSectionIndex: sectionIdentifier]];
}

- (void) insertSectionsWithIdentifiers: (NSArray *)sectionIdentifiers
           afterSectionWithIdentifier: (id)sectionIdentifier
{
  [self _insertSections: sectionIdentifiers
                atIndex: [self _requiredSectionIndex: sectionIdentifier] + 1];
}

- (void) deleteSectionsWithIdentifiers: (NSArray *)sectionIdentifiers
{
  FOR_IN(id, section, sectionIdentifiers)
    {
      NSArray *items = [_itemsBySection objectForKey: section];

      if (items != nil)
        {
          [_reloadedItems minusSet: [NSSet setWithArray: items]];
        }
      [_sections removeObject: section];
      [_itemsBySection removeObjectForKey: section];
      [_reloadedSections removeObject: section];
    }
  END_FOR_IN(sectionIdentifiers);
}

- (void) moveSectionWithIdentifier: (id)sectionIdentifier
       beforeSectionWithIdentifier: (id)otherSectionIdentifier
{
  NSUInteger fromIndex = [self _requiredSectionIndex: sectionIdentifier];
  NSUInteger toIndex = [self _requiredSectionIndex: otherSectionIdentifier];

  if ([sectionIdentifier isEqual: otherSectionIdentifier])
    {
      return;
    }

  [_sections removeObjectAtIndex: fromIndex];
  if (fromIndex < toIndex)
    {
      toIndex--;
    }

  [_sections insertObject: sectionIdentifier atIndex: toIndex];
}

- (void) moveSectionWithIdentifier: (id)sectionIdentifier
	afterSectionWithIdentifier: (id)otherSectionIdentifier
{
  NSUInteger fromIndex = [self _requiredSectionIndex: sectionIdentifier];
  NSUInteger toIndex = [self _requiredSectionIndex: otherSectionIdentifier];

  if ([sectionIdentifier isEqual: otherSectionIdentifier])
    {
      return;
    }

  [_sections removeObjectAtIndex: fromIndex];
  if (fromIndex < toIndex)
    {
      toIndex--;
    }

  [_sections insertObject: sectionIdentifier atIndex: toIndex + 1];
}

- (void) appendItemsWithIdentifiers: (NSArray *)itemIdentifiers
{
  [self appendItemsWithIdentifiers: itemIdentifiers
         intoSectionWithIdentifier: [_sections lastObject]];
}

- (void) appendItemsWithIdentifiers: (NSArray *)itemIdentifiers
         intoSectionWithIdentifier: (id)sectionIdentifier
{
  NSMutableArray *items = sectionIdentifier == nil ? nil
    : [_itemsBySection objectForKey: sectionIdentifier];

  if (items == nil)
    {
      [self _raiseInvalidArgument: @"Append a section before appending items"];
    }
  [self _validateNewItemIdentifiers: itemIdentifiers];
  [items addObjectsFromArray: itemIdentifiers];
}

- (BOOL) _findItemIdentifier: (id)itemIdentifier
		   inSection: (id *)sectionOut
		       index: (NSUInteger *)indexOut
{
  NSUInteger sectionIndex = 0;
  NSUInteger count = [_sections count];

  for (sectionIndex = 0; sectionIndex < count; sectionIndex++)
    {
      id section = [_sections objectAtIndex: sectionIndex];
      NSMutableArray *items = [_itemsBySection objectForKey: section];
      NSUInteger itemIndex = [items indexOfObject: itemIdentifier];
      if (itemIndex != NSNotFound)
	{
	  if (sectionOut)
	    {
	      *sectionOut = section;
	    }
	  if (indexOut)
	    {
	      *indexOut = itemIndex;
	    }
	  return YES;
	}
    }
  return NO;
}

- (id) sectionIdentifierForSectionContainingItemIdentifier: (id)itemIdentifier
{
  id section = nil;

  [self _findItemIdentifier: itemIdentifier inSection: &section index: NULL];
  return section;
}

- (id) _itemIdentifierForIndexPath: (NSIndexPath *)path
{
  NSUInteger section;
  NSUInteger index;
  NSArray *items;

  if ([path length] != 2)
    {
      return nil;
    }
  section = [path indexAtPosition: 0];
  index = [path indexAtPosition: 1];
  if (section >= [_sections count])
    {
      return nil;
    }
  items = [_itemsBySection objectForKey: [_sections objectAtIndex: section]];
  return index < [items count] ? [items objectAtIndex: index] : nil;
}

- (void) _validateNewItemIdentifiers: (NSArray *)itemIdentifiers
{
  NSMutableSet *seen = [NSMutableSet set];

  FOR_IN(id, item, itemIdentifiers)
    {
      if ([seen containsObject: item]
	  || [self _findItemIdentifier: item inSection: NULL index: NULL])
	{
	  [self _raiseInvalidArgument:
	    [NSString stringWithFormat: @"Item identifier %@ already exists", item]];
	}
      [seen addObject: item];
    }
  END_FOR_IN(itemIdentifiers);
}

- (void) insertItemsWithIdentifiers: (NSArray *)itemIdentifiers
	   beforeItemWithIdentifier: (id)beforeIdentifier
{
  if ([itemIdentifiers count] == 0)
    {
      return;
    }

  id section = nil;
  NSUInteger itemIndex = 0;

  if ([self _findItemIdentifier: beforeIdentifier inSection: &section index: &itemIndex])
    {
      NSMutableArray *items = [_itemsBySection objectForKey: section];
      NSIndexSet *indexes = [NSIndexSet indexSetWithIndexesInRange: NSMakeRange(itemIndex, [itemIdentifiers count])];
      [self _validateNewItemIdentifiers: itemIdentifiers];
      [items insertObjects: itemIdentifiers atIndexes: indexes];
    }
  else
    {
      [self _raiseInvalidArgument: @"Insertion target is not in the snapshot"];
    }
}

- (void) insertItemsWithIdentifiers: (NSArray *)itemIdentifiers
	    afterItemWithIdentifier: (id)afterIdentifier
{
  if ([itemIdentifiers count] == 0)
    {
      return;
    }

  id section = nil;
  NSUInteger itemIndex = 0;

  if ([self _findItemIdentifier: afterIdentifier inSection: &section index: &itemIndex])
    {
      NSMutableArray *items = [_itemsBySection objectForKey: section];
      NSUInteger start = itemIndex + 1;
      NSIndexSet *indexes = [NSIndexSet indexSetWithIndexesInRange: NSMakeRange(start, [itemIdentifiers count])];
      [self _validateNewItemIdentifiers: itemIdentifiers];
      [items insertObjects: itemIdentifiers atIndexes: indexes];
    }
  else
    {
      [self _raiseInvalidArgument: @"Insertion target is not in the snapshot"];
    }
}

- (void) deleteItemsWithIdentifiers: (NSArray *)itemIdentifiers
{
  FOR_IN(id, itemIdentifier, itemIdentifiers)
    {
      id section = nil;
      NSUInteger index = 0;
      if ([self _findItemIdentifier: itemIdentifier inSection: &section index: &index])
	{
	  NSMutableArray *items = [_itemsBySection objectForKey: section];
	  if (index < [items count])
	    {
	      [items removeObjectAtIndex: index];
	      [_reloadedItems removeObject: itemIdentifier];
	    }
	}
    }
  END_FOR_IN(itemIdentifiers);
}

- (void) moveItemWithIdentifier: (id)itemIdentifier
       beforeItemWithIdentifier: (id)toIdentifier
{
  id fromSection = nil;
  id toSection = nil;
  NSUInteger fromIndex = 0;
  NSUInteger toIndex = 0;

  if ([itemIdentifier isEqual: toIdentifier])
    {
      return;
    }

  if ([self _findItemIdentifier: itemIdentifier inSection: &fromSection index: &fromIndex] == NO
      || [self _findItemIdentifier: toIdentifier inSection: &toSection index: &toIndex] == NO)
    {
      [self _raiseInvalidArgument: @"Cannot move an unknown item"];
    }

  NSMutableArray *fromItems = [_itemsBySection objectForKey: fromSection];
  NSMutableArray *toItems = [_itemsBySection objectForKey: toSection];

  RETAIN(itemIdentifier);
  [fromItems removeObjectAtIndex: fromIndex];
  if (fromItems == toItems && fromIndex < toIndex)
    {
      toIndex--;
    }
  [toItems insertObject: itemIdentifier atIndex: toIndex];
  RELEASE(itemIdentifier);
}

- (void) moveItemWithIdentifier: (id)itemIdentifier
	afterItemWithIdentifier: (id)toIdentifier
{
  id fromSection = nil;
  id toSection = nil;
  NSUInteger fromIndex = 0;
  NSUInteger toIndex = 0;

  if ([itemIdentifier isEqual: toIdentifier])
    {
      return;
    }

  if ([self _findItemIdentifier: itemIdentifier inSection: &fromSection index: &fromIndex] == NO
      || [self _findItemIdentifier: toIdentifier inSection: &toSection index: &toIndex] == NO)
    {
      [self _raiseInvalidArgument: @"Cannot move an unknown item"];
    }

  NSMutableArray *fromItems = [_itemsBySection objectForKey: fromSection];
  NSMutableArray *toItems = [_itemsBySection objectForKey: toSection];

  RETAIN(itemIdentifier);
  [fromItems removeObjectAtIndex: fromIndex];
  if (fromItems == toItems && fromIndex < toIndex)
    {
      toIndex--;
    }
  [toItems insertObject: itemIdentifier atIndex: toIndex + 1];
  RELEASE(itemIdentifier);
}

- (void) reloadSectionsWithIdentifiers: (NSArray *)sectionIdentifiers
{
  FOR_IN(id, section, sectionIdentifiers)
    {
      [self _requiredSectionIndex: section];
    }
  END_FOR_IN(sectionIdentifiers);
  [_reloadedSections addObjectsFromArray: sectionIdentifiers];
}

- (void) reloadItemsWithIdentifiers: (NSArray *)itemIdentifiers
{
  FOR_IN(id, item, itemIdentifiers)
    {
      if (![self _findItemIdentifier: item inSection: NULL index: NULL])
        {
          [self _raiseInvalidArgument: @"Cannot reload an unknown item"];
        }
    }
  END_FOR_IN(itemIdentifiers);
  [_reloadedItems addObjectsFromArray: itemIdentifiers];
}

- (void) _clearReloads
{
  [_reloadedSections removeAllObjects];
  [_reloadedItems removeAllObjects];
}

@end

@implementation NSCollectionViewDiffableDataSource

- (id) initWithCollectionView: (NSCollectionView *)collectionView
                   delegate: (id<NSCollectionViewDiffableDataSourceDelegate>)delegate
{
  self = [super init];
  if (self != nil)
    {
      _collectionView = collectionView;
      _snapshot = [[NSDiffableDataSourceSnapshot alloc] init];
      _delegate = delegate;
      _identifierToIndexPath = [[NSMutableDictionary alloc] init];
      _creatingIndexPaths = [[NSMutableSet alloc] init];
      [_collectionView setDataSource: self];
      if ([_collectionView respondsToSelector: @selector(setPrefetchDataSource:)])
	{
	  [_collectionView setPrefetchDataSource: (id<NSCollectionViewPrefetching>)self];
	}
    }
  return self;
}

- (id) initWithCollectionView: (NSCollectionView *)collectionView
                 itemProvider: (GSCollectionViewItemProviderBlock)itemProvider
{
  self = [self initWithCollectionView: collectionView delegate: self];
  if (self != nil && itemProvider != NULL)
    {
      _itemProvider = Block_copy(itemProvider);
    }
  return self;
}

- (id<NSCollectionViewDiffableDataSourceDelegate>) delegate
{
  return _delegate;
}

- (void) setDelegate: (id<NSCollectionViewDiffableDataSourceDelegate>)delegate
{
  _delegate = delegate;
}

- (void) dealloc
{
  DESTROY(_snapshot);
  if (_itemProvider != NULL)
    {
      Block_release(_itemProvider);
    }
  if (_supplementaryViewProvider != NULL)
    {
      Block_release(_supplementaryViewProvider);
    }
  DESTROY(_identifierToIndexPath);
  DESTROY(_creatingIndexPaths);
  [super dealloc];
}

- (void) _rebuildIndexLookup
{
  [_identifierToIndexPath removeAllObjects];

  NSArray *sections = [_snapshot sectionIdentifiers];
  NSUInteger sectionIndex = 0;
  FOR_IN(id, section, sections)
    {
      NSArray *items = [_snapshot itemIdentifiersInSectionWithIdentifier: section];
      NSUInteger itemIndex = 0;
      NSUInteger count = [items count];

      for (itemIndex = 0; itemIndex < count; itemIndex++)
	{
	  NSIndexPath *path = [NSIndexPath indexPathForItem: itemIndex inSection: sectionIndex];
	  [_identifierToIndexPath setObject: path forKey: [items objectAtIndex: itemIndex]];
	}
      sectionIndex++;
    }
  END_FOR_IN(sections);
}

- (void) applySnapshot: (NSDiffableDataSourceSnapshot *)snapshot
  animatingDifferences: (BOOL)animatingDifferences
{
  NSMutableArray *selectedItems = [NSMutableArray array];

  /* A selection follows identifiers, even when sections change position. */
  if ([_collectionView respondsToSelector: @selector(selectionIndexPaths)])
    {
      NSSet *paths = [_collectionView selectionIndexPaths];

      FOR_IN(NSIndexPath *, path, paths)
        {
          id item = [self itemIdentifierForIndexPath: path];

          if (item != nil)
            {
              [selectedItems addObject: item];
            }
        }
      END_FOR_IN(paths);
    }

  if (snapshot == nil)
    {
      snapshot = [[NSDiffableDataSourceSnapshot alloc] init];
      AUTORELEASE(snapshot);
    }

  ASSIGNCOPY(_snapshot, snapshot);
  [_snapshot _clearReloads];
  [self _rebuildIndexLookup];
  [_collectionView reloadData];
  if ([selectedItems count] != 0)
    {
      NSMutableSet *paths = [NSMutableSet set];

      FOR_IN(id, item, selectedItems)
        {
          NSIndexPath *path = [self indexPathForItemIdentifier: item];

          if (path != nil)
            {
              [paths addObject: path];
            }
        }
      END_FOR_IN(selectedItems);
      [_collectionView setSelectionIndexPaths: paths];
    }

  if ([_delegate respondsToSelector:
        @selector(diffableDataSource:didApplySnapshot:)])
    {
      [_delegate diffableDataSource: self didApplySnapshot: [self snapshot]];
    }
}

- (void) applySnapshot: (NSDiffableDataSourceSnapshot *)snapshot
  animatingDifferences: (BOOL)animatingDifferences
     completionHandler: (GSDiffableDataSourceCompletionBlock)completion
{
  [self applySnapshot: snapshot animatingDifferences: animatingDifferences];
  if (completion != NULL)
    {
      CALL_BLOCK_NO_ARGS(completion);
    }
}

- (NSDiffableDataSourceSnapshot *) snapshot
{
  return AUTORELEASE([_snapshot copy]);
}

- (NSIndexPath *) indexPathForItemIdentifier: (id)itemIdentifier
{
  return [_identifierToIndexPath objectForKey: itemIdentifier];
}

- (id) itemIdentifierForIndexPath: (NSIndexPath *)indexPath
{
  return [_snapshot _itemIdentifierForIndexPath: indexPath];
}

- (NSInteger) numberOfSectionsInCollectionView: (NSCollectionView *)collectionView
{
  NSInteger count = 0;

  if (_snapshot == nil)
    {
      return 0;
    }

  count = [_snapshot numberOfSections];

  return count;
}

- (NSInteger) collectionView: (NSCollectionView *)collectionView
      numberOfItemsInSection: (NSInteger)section
{
  (void)collectionView;
  if (_snapshot == nil)
    {
      return 0;
    }

  NSArray *sections = [_snapshot sectionIdentifiers];
  if (sections == nil || section < 0 || section >= (NSInteger)[sections count])
    {
      return 0;
    }

  id sectionIdentifier = [sections objectAtIndex: section];
  if (sectionIdentifier == nil)
    {
      return 0;
    }

  return [_snapshot numberOfItemsInSection: sectionIdentifier];
}

- (NSCollectionViewItem *) collectionView: (NSCollectionView *)collectionView
      itemForRepresentedObjectAtIndexPath: (NSIndexPath *)indexPath
{
  // Recursion guard: if we're already creating an item for this index path, return nil
  if ([_creatingIndexPaths containsObject: indexPath])
    {
      return nil;
    }

  id identifier = [self itemIdentifierForIndexPath: indexPath];
  NSCollectionViewItem *result = [collectionView itemAtIndexPath: indexPath];

  if (result == nil)
    {
      if (identifier == nil || _delegate == nil)
	{
	  return nil;
	}

      if (_delegate != nil)
	{
	  // Mark that we're creating an item for this index path
	  [_creatingIndexPaths addObject: indexPath];

          result = [_delegate collectionView: collectionView
                           itemForIdentifier: identifier
                                 atIndexPath: indexPath];

	  if ([result respondsToSelector: @selector(setRepresentedObject:)])
	    {
	      [result setRepresentedObject: identifier];
	    }

	  // Always remove from the creating set
	  [_creatingIndexPaths removeObject: indexPath];
	}
    }

  return result;
}

- (NSView *) collectionView: (NSCollectionView *)collectionView
viewForSupplementaryElementOfKind: (NSCollectionViewSupplementaryElementKind)kind
		atIndexPath: (NSIndexPath *)indexPath
{
  if (_delegate != self)
    {
      if ([_delegate respondsToSelector: _cmd])
        {
          return [_delegate collectionView: collectionView
            viewForSupplementaryElementOfKind: kind atIndexPath: indexPath];
        }
      return nil;
    }

  if (_supplementaryViewProvider == NULL)
    {
      return nil;
    }

  return (NSView *)CALL_NON_NULL_BLOCK(_supplementaryViewProvider,
				      collectionView,
				      kind,
				      indexPath);
}

/* Adapter used by the block initializer's self delegate. */
- (NSCollectionViewItem *) collectionView: (NSCollectionView *)collectionView
                      itemForIdentifier: (id)identifier
                            atIndexPath: (NSIndexPath *)indexPath
{
  if (_itemProvider == NULL)
    {
      return nil;
    }
  return CALL_NON_NULL_BLOCK(_itemProvider, collectionView, indexPath, identifier);
}

- (void) collectionView: (NSCollectionView *)collectionView
prefetchItemsAtIndexPaths: (NSArray *)indexPaths
{
  /* Prefetch is currently a no-op; snapshot drives item creation. */
}

- (void) collectionView: (NSCollectionView *)collectionView
cancelPrefetchingForItemsAtIndexPaths: (NSArray *)indexPaths
{
  /* Prefetch cancellation is currently a no-op. */
}

- (void) reloadSectionsWithIdentifiers: (NSArray *)sectionIdentifiers
{
  NSMutableIndexSet *indexes = [NSMutableIndexSet indexSet];
  NSArray *sections = [_snapshot sectionIdentifiers];
  FOR_IN(id, section, sectionIdentifiers)
    {
      NSUInteger index = [sections indexOfObject: section];
      if (index != NSNotFound)
	{
	  [indexes addIndex: index];
	}
    }
  END_FOR_IN(sectionIdentifiers);
  [_collectionView reloadSections: indexes];
}

- (void) reloadItemsWithIdentifiers: (NSArray *)itemIdentifiers
{
  NSMutableArray *indexPaths = [NSMutableArray array];
  FOR_IN(id, item, itemIdentifiers)
    {
      NSIndexPath *path = [self indexPathForItemIdentifier: item];
      if (path != nil)
	{
	  [indexPaths addObject: path];
	}
    }
  END_FOR_IN(itemIdentifiers);
  [_collectionView reloadItemsAtIndexPaths: [NSSet setWithArray: indexPaths]];
}

- (GSCollectionViewSupplementaryViewProviderBlock) supplementaryViewProvider
{
  return _supplementaryViewProvider;
}

- (void) setSupplementaryViewProvider: (GSCollectionViewSupplementaryViewProviderBlock)provider
{
  __typeof__(_supplementaryViewProvider) oldProvider = _supplementaryViewProvider;
  _supplementaryViewProvider = provider != NULL ? Block_copy(provider) : NULL;
  if (oldProvider != NULL)
    {
      Block_release(oldProvider);
    }
}

@end

@implementation NSTableViewDiffableDataSource

- (id) initWithTableView: (NSTableView *)tableView
                   delegate: (id<NSTableViewDiffableDataSourceDelegate>)delegate
{
  self = [super init];
  if (self != nil)
    {
      _tableView = tableView;
      _snapshot = [[NSDiffableDataSourceSnapshot alloc] init];
      _delegate = delegate;
      _defaultRowAnimation = NSTableViewAnimationEffectFade;
      _identifierToIndexPath = [[NSMutableDictionary alloc] init];
      _creatingIndexPaths = [[NSMutableSet alloc] init];
      [_tableView setDataSource: self];
    }
  return self;
}

- (id) initWithTableView: (NSTableView *)tableView
                 cellProvider: (GSTableViewCellProviderBlock)cellProvider
{
  self = [self initWithTableView: tableView delegate: self];
  if (self != nil && cellProvider != NULL)
    {
      _cellProvider = Block_copy(cellProvider);
    }
  return self;
}

- (id<NSTableViewDiffableDataSourceDelegate>) delegate
{
  return _delegate;
}

- (void) setDelegate: (id<NSTableViewDiffableDataSourceDelegate>)delegate
{
  _delegate = delegate;
}

- (void) dealloc
{
  DESTROY(_snapshot);
  if (_cellProvider != NULL)
    {
      Block_release(_cellProvider);
    }
  if (_rowViewProvider != NULL)
    {
      Block_release(_rowViewProvider);
    }
  if (_sectionHeaderViewProvider != NULL)
    {
      Block_release(_sectionHeaderViewProvider);
    }
  DESTROY(_identifierToIndexPath);
  DESTROY(_creatingIndexPaths);
  [super dealloc];
}

- (void) _rebuildIndexLookup
{
  [_identifierToIndexPath removeAllObjects];

  NSArray *sections = [_snapshot sectionIdentifiers];
  NSUInteger sectionIndex = 0;
  FOR_IN(id, section, sections)
    {
      NSArray *items = [_snapshot itemIdentifiersInSectionWithIdentifier: section];
      NSUInteger itemIndex = 0;

      for (itemIndex = 0; itemIndex < [items count]; itemIndex++)
	{
	  NSIndexPath *path = [NSIndexPath indexPathForItem: itemIndex inSection: sectionIndex];
	  [_identifierToIndexPath setObject: path forKey: [items objectAtIndex: itemIndex]];
	}
      sectionIndex++;
    }
  END_FOR_IN(sections);
}

- (void) applySnapshot: (NSDiffableDataSourceSnapshot *)snapshot
  animatingDifferences: (BOOL)animatingDifferences
{
  NSMutableIndexSet *deletedRows = [NSMutableIndexSet indexSet];
  NSMutableIndexSet *insertedRows = [NSMutableIndexSet indexSet];
  NSMutableIndexSet *reloadedRows = [NSMutableIndexSet indexSet];

  if (snapshot == nil)
    {
      snapshot = AUTORELEASE([[NSDiffableDataSourceSnapshot alloc] init]);
    }

  NSMutableIndexSet *selection = nil;
  if ([_tableView respondsToSelector: @selector(selectedRowIndexes)])
    {
      NSIndexSet *selectedRows = [_tableView selectedRowIndexes];

      if ([selectedRows count] != 0)
        {
          NSArray *oldItems = [_snapshot itemIdentifiers];
          NSArray *newItems = [snapshot itemIdentifiers];
          NSMutableSet *selected = [NSMutableSet set];
          NSUInteger index = [selectedRows firstIndex];

          selection = [NSMutableIndexSet indexSet];
          while (index != NSNotFound && index < [oldItems count])
            {
              [selected addObject: [oldItems objectAtIndex: index]];
              index = [selectedRows indexGreaterThanIndex: index];
            }
          for (index = 0; index < [newItems count]; index++)
            {
              if ([selected containsObject: [newItems objectAtIndex: index]])
                {
                  [selection addIndex: index];
                }
            }
        }
    }

  if (animatingDifferences)
    {
      NSArray *sections = [snapshot sectionIdentifiers];
      NSArray *oldItems = [_snapshot itemIdentifiers];
      NSArray *newItems = [snapshot itemIdentifiers];
      NSMutableDictionary *oldRows = [NSMutableDictionary dictionary];
      NSSet *reloads = [snapshot _gsReloadedItems];
      NSUInteger row = 0;

      /* Deleted rows use old coordinates. Insertions and reloads use new ones. */
      [deletedRows addIndexesInRange: NSMakeRange(0, [oldItems count])];
      FOR_IN(id, item, oldItems)
        {
          [oldRows setObject: [NSNumber numberWithUnsignedInteger: row++]
                      forKey: item];
        }
      END_FOR_IN(oldItems);

      row = 0;
      FOR_IN(id, item, newItems)
        {
          NSNumber *old = [oldRows objectForKey: item];

          if (old == nil)
            {
              [insertedRows addIndex: row];
            }
          else
            {
              NSUInteger previous = [old unsignedIntegerValue];

              [deletedRows removeIndex: previous];
              if (previous != row || [reloads containsObject: item])
                {
                  [reloadedRows addIndex: row];
                }
            }
          row++;
        }
      END_FOR_IN(newItems);

      row = 0;
      FOR_IN(id, section, sections)
        {
          NSUInteger count = [snapshot numberOfItemsInSection: section];

          if ([[snapshot _gsReloadedSections] containsObject: section])
            {
              [reloadedRows addIndexesInRange: NSMakeRange(row, count)];
            }
          row += count;
        }
      END_FOR_IN(sections);
      [reloadedRows removeIndexes: insertedRows];
    }

  ASSIGNCOPY(_snapshot, snapshot);
  [_snapshot _clearReloads];
  [self _rebuildIndexLookup];

  if (animatingDifferences == NO)
    {
      [_tableView reloadData];
    }
  else
    {
      if ([deletedRows count] > 0 || [insertedRows count] > 0)
	{
	  [_tableView beginUpdates];
	  if ([deletedRows count] > 0)
	    {
	      [_tableView removeRowsAtIndexes: deletedRows
				withAnimation: _defaultRowAnimation];
	    }
	  if ([insertedRows count] > 0)
	    {
	      [_tableView insertRowsAtIndexes: insertedRows
				withAnimation: _defaultRowAnimation];
	    }
	  [_tableView endUpdates];
	}
      if ([reloadedRows count] > 0)
	{
	  NSIndexSet *columns =
	    [NSIndexSet indexSetWithIndexesInRange:
	      NSMakeRange(0, [_tableView numberOfColumns])];
	  [_tableView reloadDataForRowIndexes: reloadedRows
				columnIndexes: columns];
	}
    }

  if (selection != nil)
    {
      [_tableView selectRowIndexes: selection byExtendingSelection: NO];
    }

  if ([_delegate respondsToSelector:
        @selector(diffableDataSource:didApplySnapshot:)])
    {
      [_delegate diffableDataSource: self didApplySnapshot: [self snapshot]];
    }
}

- (void) applySnapshot: (NSDiffableDataSourceSnapshot *)snapshot
  animatingDifferences: (BOOL)animatingDifferences
            completion: (GSDiffableDataSourceCompletionBlock)completion
{
  [self applySnapshot: snapshot animatingDifferences: animatingDifferences
    completionHandler: completion];
}

- (void) applySnapshot: (NSDiffableDataSourceSnapshot *)snapshot
  animatingDifferences: (BOOL)animatingDifferences
     completionHandler: (GSDiffableDataSourceCompletionBlock)completion
{
  [self applySnapshot: snapshot animatingDifferences: animatingDifferences];
  if (completion != NULL)
    {
      CALL_BLOCK_NO_ARGS(completion);
    }
}

- (NSDiffableDataSourceSnapshot *) snapshot
{
  return AUTORELEASE([_snapshot copy]);
}

- (NSIndexPath *) indexPathForItemIdentifier: (id)itemIdentifier
{
  return [_identifierToIndexPath objectForKey: itemIdentifier];
}

- (id) itemIdentifierForIndexPath: (NSIndexPath *)indexPath
{
  return [_snapshot _itemIdentifierForIndexPath: indexPath];
}

- (id) itemIdentifierForRow: (NSInteger)row
{
  NSInteger runningTotal = 0;
  NSArray *sections = [_snapshot sectionIdentifiers];

  if (row < 0)
    {
      return nil;
    }

  FOR_IN(id, section, sections)
    {
      NSArray *items = [_snapshot itemIdentifiersInSectionWithIdentifier: section];
      NSInteger nextTotal = runningTotal + [items count];
      if (row < nextTotal)
	{
	  NSInteger localIndex = row - runningTotal;
	  return [items objectAtIndex: localIndex];
	}
      runningTotal = nextTotal;
    }
  END_FOR_IN(sections);

  return nil;
}

- (NSInteger) rowForItemIdentifier: (id)itemIdentifier
{
  return [_snapshot indexOfItemIdentifier: itemIdentifier];
}

- (id) sectionIdentifierForRow: (NSInteger)row
{
  return GSDiffableSectionForRowInSnapshot(_snapshot, row);
}

- (NSInteger) rowForSectionIdentifier: (id)sectionIdentifier
{
  return GSDiffableRowForSectionInSnapshot(_snapshot, sectionIdentifier);
}

- (NSInteger) numberOfRowsInTableView: (NSTableView *)tableView
{
  return [_snapshot numberOfItems];
}

- (void) reloadSectionsWithIdentifiers: (NSArray *)sectionIdentifiers
{
  NSMutableIndexSet *rowsToReload = [NSMutableIndexSet indexSet];
  FOR_IN(id, section, sectionIdentifiers)
    {
      NSUInteger sectionIndex = [[_snapshot sectionIdentifiers] indexOfObject: section];
      if (sectionIndex != NSNotFound)
	{
	  NSInteger runningTotal = 0;
	  NSUInteger i = 0;

	  for (i = 0; i < sectionIndex; i++)
	    {
	      id sec = [[_snapshot sectionIdentifiers] objectAtIndex: i];
	      runningTotal += [[_snapshot itemIdentifiersInSectionWithIdentifier: sec] count];
	    }

	  NSArray *items = [_snapshot itemIdentifiersInSectionWithIdentifier: section];
	  [rowsToReload addIndexesInRange: NSMakeRange(runningTotal, [items count])];
	}
    }
  END_FOR_IN(sectionIdentifiers);
  if ([rowsToReload count] > 0)
    {
      NSIndexSet *columns = [NSIndexSet indexSetWithIndexesInRange: NSMakeRange(0, [_tableView numberOfColumns])];
      [_tableView reloadDataForRowIndexes: rowsToReload columnIndexes: columns];
    }
}

- (void) reloadItemsWithIdentifiers: (NSArray *)itemIdentifiers
{
  NSMutableIndexSet *rowsToReload = [NSMutableIndexSet indexSet];
  FOR_IN(id, item, itemIdentifiers)
    {
      NSInteger runningTotal = 0;
      NSArray *sections = [_snapshot sectionIdentifiers];
      FOR_IN(id, section, sections)
	{
	  NSArray *items = [_snapshot itemIdentifiersInSectionWithIdentifier: section];
	  NSUInteger index = [items indexOfObject: item];
	  if (index != NSNotFound)
	    {
	      NSInteger row = runningTotal + index;
	      [rowsToReload addIndex: row];
	      break;
	    }
	  runningTotal += [items count];
	}
      END_FOR_IN(sections);
    }
  END_FOR_IN(itemIdentifiers);
  if ([rowsToReload count] > 0)
    {
      NSIndexSet *columns = [NSIndexSet indexSetWithIndexesInRange: NSMakeRange(0, [_tableView numberOfColumns])];
      [_tableView reloadDataForRowIndexes: rowsToReload columnIndexes: columns];
    }
}

- (id) tableView: (NSTableView *)tableView
objectValueForTableColumn: (NSTableColumn *)tableColumn
	     row: (NSInteger)rowIndex
{
  return [self itemIdentifierForRow: rowIndex];
}

- (NSView *) tableView: (NSTableView *)tableView
    viewForTableColumn: (NSTableColumn *)tableColumn
		   row: (NSInteger)rowIndex
{
  id identifier = [self itemIdentifierForRow: rowIndex];
  if (identifier == nil)
    {
      return nil;
    }

  NSView *view = [_delegate tableView: tableView
                          viewForIdentifier: identifier
                                tableColumn: tableColumn row: rowIndex];
  if (view != nil)
    {
      return view;
    }

  // Fallback to a simple text field if no provider is supplied.
  NSTextField *textField = [[NSTextField alloc] init];
  [textField setEditable: NO];
  [textField setBordered: NO];
  [textField setBackgroundColor: [NSColor clearColor]];
  [textField setStringValue: [identifier description]];
  return AUTORELEASE(textField);
}

/* Adapter used by the block initializer's self delegate. */
- (NSView *) tableView: (NSTableView *)tableView
    viewForIdentifier: (id)identifier
          tableColumn: (NSTableColumn *)tableColumn
                  row: (NSInteger)row
{
  if (_cellProvider == NULL)
    {
      return nil;
    }
  return CALL_NON_NULL_BLOCK(_cellProvider, tableView, tableColumn, row, identifier);
}

- (NSTableRowView *) tableView: (NSTableView *)tableView
		  rowViewForRow: (NSInteger)rowIndex
{
  id identifier = [self itemIdentifierForRow: rowIndex];

  if ([_delegate respondsToSelector:
        @selector(tableView:rowViewForIdentifier:row:)])
    {
      return [_delegate tableView: tableView rowViewForIdentifier: identifier
                             row: rowIndex];
    }
  return nil;
}

- (NSTableRowView *) tableView: (NSTableView *)tableView
         rowViewForIdentifier: (id)identifier
                          row: (NSInteger)rowIndex
{
  if (_rowViewProvider == NULL)
    {
      return nil;
    }

  return (NSTableRowView *)CALL_NON_NULL_BLOCK(_rowViewProvider,
					      tableView,
					      rowIndex,
					      identifier);
}

- (NSView *) tableView: (NSTableView *)tableView
 viewForSectionHeaderInSection: (NSInteger)section
{
  NSArray *sections = [_snapshot sectionIdentifiers];
  id sectionIdentifier = nil;

  if (section < 0 || section >= (NSInteger)[sections count]
      || ![_delegate respondsToSelector:
        @selector(tableView:viewForSectionIdentifier:inSection:)])
    {
      return nil;
    }

  sectionIdentifier = [sections objectAtIndex: section];
  return [_delegate tableView: tableView viewForSectionIdentifier: sectionIdentifier
                   inSection: section];
}

- (NSView *) tableView: (NSTableView *)tableView
 viewForSectionIdentifier: (id)sectionIdentifier
              inSection: (NSInteger)section
{
  if (_sectionHeaderViewProvider == NULL)
    {
      return nil;
    }
  return (NSView *)CALL_NON_NULL_BLOCK(_sectionHeaderViewProvider,
				      tableView,
				      section,
				      sectionIdentifier);
}

- (NSTableViewAnimationOptions) defaultRowAnimation
{
  return _defaultRowAnimation;
}

- (void) setDefaultRowAnimation: (NSTableViewAnimationOptions)animation
{
  _defaultRowAnimation = animation;
}

- (GSTableViewRowViewProviderBlock) rowViewProvider
{
  return _rowViewProvider;
}

- (void) setRowViewProvider: (GSTableViewRowViewProviderBlock)provider
{
  __typeof__(_rowViewProvider) oldProvider = _rowViewProvider;
  _rowViewProvider = provider != NULL ? Block_copy(provider) : NULL;
  if (oldProvider != NULL)
    {
      Block_release(oldProvider);
    }
}

- (GSTableViewSectionHeaderViewProviderBlock) sectionHeaderViewProvider
{
  return _sectionHeaderViewProvider;
}

- (void) setSectionHeaderViewProvider: (GSTableViewSectionHeaderViewProviderBlock)provider
{
  __typeof__(_sectionHeaderViewProvider) oldProvider = _sectionHeaderViewProvider;
  _sectionHeaderViewProvider = provider != NULL ? Block_copy(provider) : NULL;
  if (oldProvider != NULL)
    {
      Block_release(oldProvider);
    }
}

@end
