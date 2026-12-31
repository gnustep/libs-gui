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
#import <Foundation/NSInvocation.h>
#import <Foundation/NSLock.h>
#import <Foundation/NSThread.h>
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
#import "GSListAnimation.h"

@interface NSDiffableDataSourceSnapshot (GSDiffablePrivate)

- (void) _validateNewItemIdentifiers: (NSArray *)itemIdentifiers;
- (NSSet *) _gsReloadedSections;
- (NSSet *) _gsReloadedItems;

@end

/* Section and item identifiers occupy independent namespaces. */
@interface GSTableSnapshotRows : NSObject
{
@public
  NSMutableArray *identifiers;
  NSMutableArray *sections;
  NSMutableDictionary *itemRows;
  NSMutableDictionary *sectionRows;
  NSMutableIndexSet *headers;
}

- (id) initWithSnapshot: (NSDiffableDataSourceSnapshot *)snapshot
            showHeaders: (BOOL)showHeaders;

@end

@implementation GSTableSnapshotRows

- (id) initWithSnapshot: (NSDiffableDataSourceSnapshot *)snapshot
            showHeaders: (BOOL)showHeaders
{
  self = [super init];
  if (self != nil)
    {
      NSArray *keys = [snapshot sectionIdentifiers];

      identifiers = [[NSMutableArray alloc] init];
      sections = [[NSMutableArray alloc] init];
      itemRows = [[NSMutableDictionary alloc] init];
      sectionRows = [[NSMutableDictionary alloc] init];
      headers = [[NSMutableIndexSet alloc] init];
      FOR_IN(id, section, keys)
        {
          NSArray *items =
            [snapshot itemIdentifiersInSectionWithIdentifier: section];
          NSUInteger start = [identifiers count];

          if (showHeaders || [items count] != 0)
            {
              NSNumber *row = [NSNumber numberWithUnsignedInteger: start];

              [sectionRows setObject: row forKey: section];
            }
          if (showHeaders)
            {
              [headers addIndex: start];
              [identifiers addObject: section];
              [sections addObject: section];
            }
          FOR_IN(id, item, items)
            {
              NSNumber *row =
                [NSNumber numberWithUnsignedInteger: [identifiers count]];

              [itemRows setObject: row forKey: item];
              [identifiers addObject: item];
              [sections addObject: section];
            }
          END_FOR_IN(items);
        }
      END_FOR_IN(keys);
    }
  return self;
}

- (void) dealloc
{
  RELEASE(identifiers);
  RELEASE(sections);
  RELEASE(itemRows);
  RELEASE(sectionRows);
  RELEASE(headers);
  DEALLOC;
}

@end

/* Both data sources publish immutable copies. Only the pointer exchange
   needs locking. Copying identifiers and releasing the previous snapshot
   can run application code, so do both outside the lock. */
static NSLock *snapshotLock;

@implementation NSDiffableDataSourceSnapshot

+ (void) initialize
{
  if (self == [NSDiffableDataSourceSnapshot class])
    {
      snapshotLock = [[NSLock alloc] init];
    }
}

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
  DEALLOC;
}

- (id) copyWithZone: (NSZone *)zone
{
  NSDiffableDataSourceSnapshot  *copy;
  NSMutableDictionary           *copiedItems;
  NSMutableArray                *copiedSections;
  NSEnumerator                  *sectionEnumerator;
  id                            section;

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
      if ([_itemsBySection objectForKey: section]
          || [seen containsObject: section])
        {
          [self _raiseInvalidArgument:
            [NSString stringWithFormat:
              @"Section identifier %@ already exists", section]];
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
      [self _raiseInvalidArgument:
        @"Section identifier is not in the snapshot"];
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
            [NSString stringWithFormat:
              @"Item identifier %@ already exists", item]];
        }
      [seen addObject: item];
    }
  END_FOR_IN(itemIdentifiers);
}

- (void) insertItemsWithIdentifiers: (NSArray *)itemIdentifiers
           beforeItemWithIdentifier: (id)beforeIdentifier
{
  id section = nil;
  NSUInteger itemIndex = 0;

  if ([itemIdentifiers count] == 0)
    {
      return;
    }

  if ([self _findItemIdentifier: beforeIdentifier
      inSection: &section index: &itemIndex])
    {
      NSMutableArray *items = [_itemsBySection objectForKey: section];
      NSIndexSet *indexes =
        [NSIndexSet indexSetWithIndexesInRange:
          NSMakeRange(itemIndex, [itemIdentifiers count])];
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
  id section = nil;
  NSUInteger itemIndex = 0;

  if ([itemIdentifiers count] == 0)
    {
      return;
    }

  if ([self _findItemIdentifier: afterIdentifier
      inSection: &section index: &itemIndex])
    {
      NSMutableArray *items = [_itemsBySection objectForKey: section];
      NSUInteger start = itemIndex + 1;
      NSIndexSet *indexes =
        [NSIndexSet indexSetWithIndexesInRange:
          NSMakeRange(start, [itemIdentifiers count])];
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
      if ([self _findItemIdentifier: itemIdentifier
          inSection: &section index: &index])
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
  NSMutableArray *fromItems;
  NSMutableArray *toItems;

  if ([itemIdentifier isEqual: toIdentifier])
    {
      return;
    }

  if ([self _findItemIdentifier: itemIdentifier
      inSection: &fromSection index: &fromIndex] == NO
      || [self _findItemIdentifier: toIdentifier
          inSection: &toSection index: &toIndex] == NO)
    {
      [self _raiseInvalidArgument: @"Cannot move an unknown item"];
    }

  fromItems = [_itemsBySection objectForKey: fromSection];
  toItems = [_itemsBySection objectForKey: toSection];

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
  NSMutableArray *fromItems;
  NSMutableArray *toItems;

  if ([itemIdentifier isEqual: toIdentifier])
    {
      return;
    }

  if ([self _findItemIdentifier: itemIdentifier
      inSection: &fromSection index: &fromIndex] == NO
      || [self _findItemIdentifier: toIdentifier
          inSection: &toSection index: &toIndex] == NO)
    {
      [self _raiseInvalidArgument: @"Cannot move an unknown item"];
    }

  fromItems = [_itemsBySection objectForKey: fromSection];
  toItems = [_itemsBySection objectForKey: toSection];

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

static void
GSBuildIndexLookup(NSDiffableDataSourceSnapshot *snapshot,
                   NSMutableDictionary *lookup)
{
  NSArray *sections = [snapshot sectionIdentifiers];
  NSUInteger sectionIndex = 0;

  [lookup removeAllObjects];
  FOR_IN(id, section, sections)
    {
      NSArray *items =
        [snapshot itemIdentifiersInSectionWithIdentifier: section];
      NSUInteger itemIndex = 0;

      FOR_IN(id, item, items)
        {
          NSIndexPath *path = [NSIndexPath indexPathForItem: itemIndex
                                                  inSection: sectionIndex];

          [lookup setObject: path forKey: item];
          itemIndex++;
        }
      END_FOR_IN(items);
      sectionIndex++;
    }
  END_FOR_IN(sections);
}

static void
GSStoreSnapshot(NSDiffableDataSourceSnapshot **slot,
                NSDiffableDataSourceSnapshot *snapshot)
{
  NSDiffableDataSourceSnapshot *copy = [snapshot copy];
  NSDiffableDataSourceSnapshot *previous;

  [copy _clearReloads];
  [snapshotLock lock];
  previous = *slot;
  *slot = copy;
  [snapshotLock unlock];
  RELEASE(previous);
}

static NSDiffableDataSourceSnapshot *
GSReadSnapshot(NSDiffableDataSourceSnapshot **slot)
{
  NSDiffableDataSourceSnapshot *current;

  [snapshotLock lock];
  current = RETAIN(*slot);
  [snapshotLock unlock];
  AUTORELEASE(current);
  return AUTORELEASE([current copy]);
}

/* Copy at submission time. The caller can reuse its mutable snapshot as
   soon as apply returns. Retaining the invocation also keeps the source
   and its completion adapter alive until the main run loop receives it. */
static void
GSQueueSnapshot(id source, SEL selector, NSDiffableDataSourceSnapshot *snapshot,
                BOOL animate, id completion)
{
  NSInvocation *request = [NSInvocation invocationWithMethodSignature:
    [source methodSignatureForSelector: selector]];
  NSDiffableDataSourceSnapshot *copy = [snapshot copy];

  [request setTarget: source];
  [request setSelector: selector];
  [request setArgument: &copy atIndex: 2];
  [request setArgument: &animate atIndex: 3];
  [request setArgument: &completion atIndex: 4];
  [request retainArguments];
  RELEASE(copy);
  [request performSelectorOnMainThread: @selector(invoke)
                            withObject: nil waitUntilDone: NO];
}

/* The animation and provider paths use ordinary Objective-C messages.
   Only callers of the Cocoa completion APIs need a copied block. */
@interface GSDiffableBlockCompletion : NSObject <GSListAnimationDelegate>
{
  id<GSListAnimationDelegate> _source;
  GSDiffableDataSourceCompletionBlock _block;
}

- (id) initWithSource: (id<GSListAnimationDelegate>)source
                block: (GSDiffableDataSourceCompletionBlock)block;

@end

@implementation GSDiffableBlockCompletion

- (id) initWithSource: (id<GSListAnimationDelegate>)source
                block: (GSDiffableDataSourceCompletionBlock)block
{
  self = [super init];
  if (self != nil)
    {
      _source = RETAIN(source);
      _block = Block_copy(block);
    }
  return self;
}

- (void) dealloc
{
  RELEASE(_source);
  if (_block != NULL)
    {
      Block_release(_block);
    }
  DEALLOC;
}

- (void) _gsListAnimationDidFinish
{
  [_source _gsListAnimationDidFinish];
  CALL_BLOCK_NO_ARGS(_block);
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
      if ([_collectionView respondsToSelector:
        @selector(setPrefetchDataSource:)])
        {
          [_collectionView setPrefetchDataSource: self];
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
  DEALLOC;
}

- (void) _gsListAnimationDidFinish
{
  if ([_delegate respondsToSelector:
    @selector(diffableDataSource:didApplySnapshot:)])
    {
      [_delegate diffableDataSource: self didApplySnapshot: [self snapshot]];
    }
}

- (void) _applySnapshot: (NSDiffableDataSourceSnapshot *)snapshot
   animatingDifferences: (BOOL)animatingDifferences
     completionDelegate: (id<GSListAnimationDelegate>)completionDelegate
{
  GSListAnimation *animation;
  NSMutableDictionary *oldPaths;
  NSMutableDictionary *destinations;
  NSMutableArray *selectedItems;

  if ([NSThread isMainThread] == NO)
    {
      GSQueueSnapshot(self, _cmd, snapshot, animatingDifferences,
                      completionDelegate);
      return;
    }

  oldPaths = [NSMutableDictionary dictionary];
  destinations = [NSMutableDictionary dictionary];
  selectedItems = [NSMutableArray array];
  [GSListAnimation finishForView: _collectionView];
  animation = AUTORELEASE([[GSListAnimation alloc] initWithView: _collectionView
    options: animatingDifferences ? NSTableViewAnimationEffectFade : 0]);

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

  if (animatingDifferences)
    {
      NSArray *sections = [snapshot sectionIdentifiers];
      NSArray *oldSections = [_snapshot sectionIdentifiers];
      NSMutableDictionary *positions = [NSMutableDictionary dictionary];
      NSUInteger sectionIndex = 0;

      FOR_IN(id, oldSection, oldSections)
        {
          NSNumber *index = [NSNumber numberWithUnsignedInteger: sectionIndex];

          [positions setObject: index forKey: oldSection];
          sectionIndex++;
        }
      END_FOR_IN(oldSections);
      sectionIndex = 0;

      FOR_IN(id, section, sections)
        {
          if (![[snapshot _gsReloadedSections] containsObject: section])
            {
              NSArray *items =
                [snapshot itemIdentifiersInSectionWithIdentifier: section];
              NSUInteger index = 0;
              NSNumber *prior = [positions objectForKey: section];

              if (prior != nil)
                {
                  NSNumber *destination =
                    [NSNumber numberWithUnsignedInteger: sectionIndex];

                  [destinations setObject: destination forKey: prior];
                }
              FOR_IN(id, item, items)
                {
                  NSIndexPath *old =
                    [_identifierToIndexPath objectForKey: item];

                  if (old != nil
                      && ![[snapshot _gsReloadedItems] containsObject: item])
                    {
                      NSIndexPath *path = [NSIndexPath indexPathForItem: index
                        inSection: sectionIndex];
                      [oldPaths setObject: old forKey: path];
                    }
                  index++;
                }
              END_FOR_IN(items);
            }
          sectionIndex++;
        }
      END_FOR_IN(sections);
    }
  GSStoreSnapshot(&_snapshot, snapshot);
  GSBuildIndexLookup(_snapshot, _identifierToIndexPath);
  if (animatingDifferences
      && [_collectionView respondsToSelector:
        @selector(_gsUpdateItems:sections:animation:)])
    {
      [_collectionView _gsUpdateItems: oldPaths
                             sections: destinations
                            animation: animation];
    }
  else
    {
      [_collectionView reloadData];
    }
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
      /* Reloading a selected item can replace its view without changing
         the path set, in which case setSelectionIndexPaths: is a no-op. */
      FOR_IN(NSIndexPath *, selectedPath, paths)
        {
          [[_collectionView itemAtIndexPath: selectedPath] setSelected: YES];
        }
      END_FOR_IN(paths);
    }

  [animation startWithDelegate: completionDelegate];
}

- (void) applySnapshot: (NSDiffableDataSourceSnapshot *)snapshot
  animatingDifferences: (BOOL)animatingDifferences
{
  [self _applySnapshot: snapshot animatingDifferences: animatingDifferences
    completionDelegate: self];
}

- (void) applySnapshot: (NSDiffableDataSourceSnapshot *)snapshot
  animatingDifferences: (BOOL)animatingDifferences
     completionHandler: (GSDiffableDataSourceCompletionBlock)completion
{
  id<GSListAnimationDelegate> callback = self;

  if (completion != NULL)
    {
      callback = AUTORELEASE([[GSDiffableBlockCompletion alloc]
        initWithSource: self block: completion]);
    }
  [self _applySnapshot: snapshot animatingDifferences: animatingDifferences
    completionDelegate: callback];
}

- (NSDiffableDataSourceSnapshot *) snapshot
{
  return GSReadSnapshot(&_snapshot);
}

- (NSIndexPath *) indexPathForItemIdentifier: (id)itemIdentifier
{
  return [_identifierToIndexPath objectForKey: itemIdentifier];
}

- (id) itemIdentifierForIndexPath: (NSIndexPath *)indexPath
{
  return [_snapshot _itemIdentifierForIndexPath: indexPath];
}

- (NSInteger) numberOfSectionsInCollectionView:
  (NSCollectionView *)collectionView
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
  NSArray *sections = [_snapshot sectionIdentifiers];
  id sectionIdentifier;

  if (section < 0 || (NSUInteger)section >= [sections count])
    {
      return 0;
    }
  sectionIdentifier = [sections objectAtIndex: section];
  return [_snapshot numberOfItemsInSection: sectionIdentifier];
}

- (NSCollectionViewItem *) collectionView: (NSCollectionView *)collectionView
      itemForRepresentedObjectAtIndexPath: (NSIndexPath *)indexPath
{
  id identifier;
  NSCollectionViewItem *result;

  /* An item provider can ask the collection view for the same item. */
  if ([_creatingIndexPaths containsObject: indexPath])
    {
      return nil;
    }
  result = [collectionView itemAtIndexPath: indexPath];
  if (result != nil)
    {
      return result;
    }
  identifier = [self itemIdentifierForIndexPath: indexPath];
  if (identifier == nil || _delegate == nil)
    {
      return nil;
    }

  [_creatingIndexPaths addObject: indexPath];
  NS_DURING
    result = [_delegate collectionView: collectionView
                     itemForIdentifier: identifier
                           atIndexPath: indexPath];
    if ([result respondsToSelector: @selector(setRepresentedObject:)])
      {
        [result setRepresentedObject: identifier];
      }
  NS_HANDLER
    [_creatingIndexPaths removeObject: indexPath];
    [localException raise];
  NS_ENDHANDLER
  [_creatingIndexPaths removeObject: indexPath];
  return result;
}

- (NSView *) collectionView: (NSCollectionView *)collectionView
  viewForSupplementaryElementOfKind:
    (NSCollectionViewSupplementaryElementKind)kind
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

  return CALL_BLOCK_RET(_supplementaryViewProvider, NSView *,
                        collectionView, kind, indexPath);
}

/* Adapter used by the block initializer's self delegate. */
- (NSCollectionViewItem *) collectionView: (NSCollectionView *)collectionView
                      itemForIdentifier: (id)identifier
                            atIndexPath: (NSIndexPath *)indexPath
{
  return CALL_BLOCK_RET(_itemProvider, NSCollectionViewItem *,
                        collectionView, indexPath, identifier);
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
  NSMutableSet *indexPaths = [NSMutableSet set];

  FOR_IN(id, item, itemIdentifiers)
    {
      NSIndexPath *path = [self indexPathForItemIdentifier: item];
      if (path != nil)
        {
          [indexPaths addObject: path];
        }
    }
  END_FOR_IN(itemIdentifiers);
  [_collectionView reloadItemsAtIndexPaths: indexPaths];
}

- (GSCollectionViewSupplementaryViewProviderBlock) supplementaryViewProvider
{
  return _supplementaryViewProvider;
}

- (void) setSupplementaryViewProvider:
  (GSCollectionViewSupplementaryViewProviderBlock)provider
{
  GSCollectionViewSupplementaryViewProviderBlock oldProvider =
    _supplementaryViewProvider;
  _supplementaryViewProvider = provider != NULL ? Block_copy(provider) : NULL;
  if (oldProvider != NULL)
    {
      Block_release(oldProvider);
    }
}

@end

@implementation NSTableViewDiffableDataSource

- (BOOL) _hasHeaders
{
  return _delegate == self ? _sectionHeaderViewProvider != NULL :
    [_delegate respondsToSelector:
      @selector(tableView:viewForSectionIdentifier:inSection:)];
}

- (void) _refreshRows
{
  GSTableSnapshotRows *rows = [[GSTableSnapshotRows alloc]
    initWithSnapshot: _snapshot showHeaders: [self _hasHeaders]];

  RELEASE(_rowMapping);
  _rowMapping = rows;
}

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
      [self _refreshRows];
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
  [self _refreshRows];
  if ([_snapshot numberOfSections])
    {
      [_tableView reloadData];
    }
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
  DESTROY(_rowMapping);
  DEALLOC;
}

- (void) _gsListAnimationDidFinish
{
  if ([_delegate respondsToSelector:
    @selector(diffableDataSource:didApplySnapshot:)])
    {
      [_delegate diffableDataSource: self didApplySnapshot: [self snapshot]];
    }
}

- (void) _applySnapshot: (NSDiffableDataSourceSnapshot *)snapshot
   animatingDifferences: (BOOL)animatingDifferences
     completionDelegate: (id<GSListAnimationDelegate>)completionDelegate
{
  GSTableSnapshotRows *old;
  GSListAnimation *animation;
  NSMutableDictionary *destinations;
  NSMutableIndexSet *selection;
  NSMutableIndexSet *reloads;
  NSIndexSet *selected = nil;
  NSUInteger row;
  NSUInteger rowCount;

  if ([NSThread isMainThread] == NO)
    {
      GSQueueSnapshot(self, _cmd, snapshot, animatingDifferences,
                      completionDelegate);
      return;
    }

  destinations = [NSMutableDictionary dictionary];
  selection = [NSMutableIndexSet indexSet];
  reloads = [NSMutableIndexSet indexSet];
  [GSListAnimation finishForView: _tableView];
  animation = AUTORELEASE([[GSListAnimation alloc] initWithView: _tableView
    options: animatingDifferences ? _defaultRowAnimation : 0]);
  if (snapshot == nil)
    {
      snapshot = AUTORELEASE([[NSDiffableDataSourceSnapshot alloc] init]);
    }
  if ([_tableView respondsToSelector: @selector(selectedRowIndexes)])
    {
      selected = AUTORELEASE([[_tableView selectedRowIndexes] copy]);
    }
  old = AUTORELEASE(RETAIN(_rowMapping));
  GSStoreSnapshot(&_snapshot, snapshot);
  GSBuildIndexLookup(_snapshot, _identifierToIndexPath);
  [self _refreshRows];

  /* Compute simultaneous moves in one pass. A reloaded row keeps its
     selection but does not reuse its old row or cell views. */
  rowCount = (animatingDifferences || [selected count] > 0)
    ? [_rowMapping->identifiers count] : 0;
  for (row = 0; row < rowCount; row++)
    {
      BOOL header = [_rowMapping->headers containsIndex: row];
      id key = [_rowMapping->identifiers objectAtIndex: row];
      id section = [_rowMapping->sections objectAtIndex: row];
      NSNumber *prior = header ? [old->sectionRows objectForKey: key]
                               : [old->itemRows objectForKey: key];

      if (prior == nil
          || (header && ![old->headers containsIndex:
            [prior unsignedIntegerValue]]))
        {
          continue;
        }
      if ([selected containsIndex: [prior unsignedIntegerValue]])
        {
          [selection addIndex: row];
        }
      if ([[snapshot _gsReloadedSections] containsObject: section]
          || (!header && [[snapshot _gsReloadedItems] containsObject: key]))
        {
          [reloads addIndex: row];
        }
      else
        {
          [destinations setObject: [NSNumber numberWithUnsignedInteger: row]
                           forKey: prior];
        }
    }

  if (!animatingDifferences)
    {
      [_tableView reloadData];
    }
  else if ([_tableView respondsToSelector: @selector(_gsUpdateRows:animation:)])
    {
      [_tableView _gsUpdateRows: destinations animation: animation];
    }
  else if ([reloads count])
    {
      NSIndexSet *columns = [NSIndexSet indexSetWithIndexesInRange:
        NSMakeRange(0, [_tableView numberOfColumns])];
      [_tableView reloadDataForRowIndexes: reloads columnIndexes: columns];
    }
  if ([selected count] != 0)
    {
      [_tableView selectRowIndexes: selection byExtendingSelection: NO];
    }
  [animation startWithDelegate: completionDelegate];
}

- (void) applySnapshot: (NSDiffableDataSourceSnapshot *)snapshot
  animatingDifferences: (BOOL)animatingDifferences
{
  [self _applySnapshot: snapshot animatingDifferences: animatingDifferences
    completionDelegate: self];
}

- (void) applySnapshot: (NSDiffableDataSourceSnapshot *)snapshot
  animatingDifferences: (BOOL)animatingDifferences
            completion: (GSDiffableDataSourceCompletionBlock)completion
{
  id<GSListAnimationDelegate> callback = self;

  if (completion != NULL)
    {
      callback = AUTORELEASE([[GSDiffableBlockCompletion alloc]
        initWithSource: self block: completion]);
    }
  [self _applySnapshot: snapshot animatingDifferences: animatingDifferences
    completionDelegate: callback];
}

- (void) applySnapshot: (NSDiffableDataSourceSnapshot *)snapshot
  animatingDifferences: (BOOL)animatingDifferences
     completionHandler: (GSDiffableDataSourceCompletionBlock)completion
{
  [self applySnapshot: snapshot animatingDifferences: animatingDifferences
            completion: completion];
}

- (NSDiffableDataSourceSnapshot *) snapshot
{
  return GSReadSnapshot(&_snapshot);
}

- (NSIndexPath *) indexPathForItemIdentifier: (id)itemIdentifier
{
  return [_identifierToIndexPath objectForKey: itemIdentifier];
}

- (id) itemIdentifierForIndexPath: (NSIndexPath *)indexPath
{
  return [_snapshot _itemIdentifierForIndexPath: indexPath];
}

- (BOOL) _gsIsHeaderRow: (NSInteger)row
{
  return row >= 0 && [_rowMapping->headers containsIndex: row];
}

- (id) itemIdentifierForRow: (NSInteger)row
{
  if (row < 0 || (NSUInteger)row >= [_rowMapping->identifiers count]
      || [self _gsIsHeaderRow: row])
    {
      return nil;
    }
  return [_rowMapping->identifiers objectAtIndex: row];
}

- (NSInteger) rowForItemIdentifier: (id)itemIdentifier
{
  NSNumber *row = [_rowMapping->itemRows objectForKey: itemIdentifier];

  return row == nil ? (NSInteger)NSNotFound : [row integerValue];
}

- (id) sectionIdentifierForRow: (NSInteger)row
{
  if (row < 0 || (NSUInteger)row >= [_rowMapping->sections count])
    {
      return nil;
    }
  return [_rowMapping->sections objectAtIndex: row];
}

- (NSInteger) rowForSectionIdentifier: (id)sectionIdentifier
{
  NSNumber *row = [_rowMapping->sectionRows objectForKey: sectionIdentifier];

  return row == nil ? (NSInteger)NSNotFound : [row integerValue];
}

- (NSInteger) numberOfRowsInTableView: (NSTableView *)tableView
{
  return [_rowMapping->identifiers count];
}

- (void) reloadSectionsWithIdentifiers: (NSArray *)sectionIdentifiers
{
  NSDiffableDataSourceSnapshot *snapshot = [self snapshot];

  [snapshot reloadSectionsWithIdentifiers: sectionIdentifiers];
  [self applySnapshot: snapshot animatingDifferences: YES];
}

- (void) reloadItemsWithIdentifiers: (NSArray *)itemIdentifiers
{
  NSDiffableDataSourceSnapshot *snapshot = [self snapshot];

  [snapshot reloadItemsWithIdentifiers: itemIdentifiers];
  [self applySnapshot: snapshot animatingDifferences: YES];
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
  NSView *view;
  NSTextField *textField;

  if ([self _gsIsHeaderRow: rowIndex])
    {
      id section = [self sectionIdentifierForRow: rowIndex];
      return [self tableView: tableView viewForSectionHeaderInSection:
        [_snapshot indexOfSectionIdentifier: section]];
    }
  if (identifier == nil)
    {
      return nil;
    }

  view = [_delegate tableView: tableView
            viewForIdentifier: identifier
                  tableColumn: tableColumn
                          row: rowIndex];
  if (view != nil)
    {
      return view;
    }

  /* Supply a text field when the provider returns no view. */
  textField = [[NSTextField alloc] init];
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
  return CALL_BLOCK_RET(_cellProvider, NSView *,
                        tableView, tableColumn, row, identifier);
}

- (NSTableRowView *) tableView: (NSTableView *)tableView
                  rowViewForRow: (NSInteger)rowIndex
{
  id identifier = [self itemIdentifierForRow: rowIndex];

  if (identifier != nil && [_delegate respondsToSelector:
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
  return CALL_BLOCK_RET(_rowViewProvider, NSTableRowView *,
                        tableView, rowIndex, identifier);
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
  return [_delegate tableView: tableView
    viewForSectionIdentifier: sectionIdentifier
                   inSection: section];
}

- (NSView *) tableView: (NSTableView *)tableView
 viewForSectionIdentifier: (id)sectionIdentifier
              inSection: (NSInteger)section
{
  return CALL_BLOCK_RET(_sectionHeaderViewProvider, NSView *,
                        tableView, section, sectionIdentifier);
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
  GSTableViewRowViewProviderBlock oldProvider = _rowViewProvider;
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

- (void) setSectionHeaderViewProvider:
  (GSTableViewSectionHeaderViewProviderBlock)provider
{
  GSTableViewSectionHeaderViewProviderBlock oldProvider =
    _sectionHeaderViewProvider;
  _sectionHeaderViewProvider = provider != NULL ? Block_copy(provider) : NULL;
  if (oldProvider != NULL)
    {
      Block_release(oldProvider);
    }
  if (_delegate == self && [_snapshot numberOfSections])
    {
      [self _refreshRows];
      [_tableView reloadData];
    }
}

@end
