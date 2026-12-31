/** <title>NSCollectionView</title>

   Copyright (C) 2013, 2021 Free Software Foundation, Inc.

   Author: Doug Simons (doug.simons@testplant.com)
	   Frank LeGrand (frank.legrand@testplant.com)
	   Gregory Casamento (greg.casamento@gmail.com)
	   (Incorporate NSCollectionViewLayout logic)

   Date: February 2013, December 2021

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

#import <Foundation/NSGeometry.h>
#import <Foundation/NSIndexSet.h>
#import <Foundation/NSSet.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSMapTable.h>
#import <Foundation/NSKeyedArchiver.h>

#import "AppKit/NSApplication.h"
#import "AppKit/NSClipView.h"
#import "AppKit/NSCollectionView.h"
#import "AppKit/NSCollectionViewItem.h"
#import "AppKit/NSCollectionViewLayout.h"
#import "AppKit/NSCollectionViewGridLayout.h"
#import "AppKit/NSCollectionViewFlowLayout.h"
#import <GNUstepBase/GSBlocks.h>
#import "AppKit/NSColor.h"
#import "AppKit/NSEvent.h"
#import "AppKit/NSGraphics.h"
#import "AppKit/NSImage.h"
#import "AppKit/NSKeyValueBinding.h"
#import "AppKit/NSNib.h"
#import "AppKit/NSPasteboard.h"
#import "AppKit/NSWindow.h"

#import "GSGuiPrivate.h"
#import "GSFastEnumeration.h"
#import "GSListAnimation.h"

#include <math.h>

APPKIT_DECLARE NSString* NSCollectionViewMinItemSizeKey              = @"NSMinGridSize";
APPKIT_DECLARE NSString* NSCollectionViewMaxItemSizeKey              = @"NSMaxGridSize";
APPKIT_DECLARE NSString* NSCollectionViewMaxNumberOfRowsKey          = @"NSMaxNumberOfGridRows";
APPKIT_DECLARE NSString* NSCollectionViewMaxNumberOfColumnsKey       = @"NSMaxNumberOfGridColumns";
APPKIT_DECLARE NSString* NSCollectionViewSelectableKey               = @"NSSelectable";
APPKIT_DECLARE NSString* NSCollectionViewAllowsMultipleSelectionKey  = @"NSAllowsMultipleSelection";
APPKIT_DECLARE NSString* NSCollectionViewBackgroundColorsKey         = @"NSBackgroundColors";
APPKIT_DECLARE NSString* NSCollectionViewLayoutKey                   = @"NSCollectionViewLayout";

APPKIT_DECLARE NSCollectionViewSupplementaryElementKind GSNoSupplementaryElement  = @"GSNoSupplementaryElement"; // private

/*
 * Private helper macro to check, if the method given via the selector sel
 * has been overridden in the current subclass.
 */
#define OVERRIDDEN(sel) ([_collectionViewLayout methodForSelector: @selector(sel)] != [[NSCollectionViewLayout class] instanceMethodForSelector: @selector(sel)])

/*
 * Class variables
 */
static NSString *_placeholderItem = nil;

/* A batch uses old coordinates for removals and reloads and final
   coordinates for insertions. Moves reserve a position on each side. */
@interface GSCollectionBatch : NSObject <GSListAnimationDelegate>
{
@public
  NSMutableIndexSet *removedSections;
  NSMutableIndexSet *insertedSections;
  NSMutableIndexSet *reloadSections;
  NSMutableDictionary *sectionMoves;
  NSMutableSet *removed;
  NSMutableSet *inserted;
  NSMutableSet *reloads;
  NSMutableDictionary *moves;
  GSCollectionViewCompletionHandlerBlock completion;
}

@end

@implementation GSCollectionBatch

- (id) init
{
  self = [super init];
  if (self != nil)
    {
      removedSections = [[NSMutableIndexSet alloc] init];
      insertedSections = [[NSMutableIndexSet alloc] init];
      reloadSections = [[NSMutableIndexSet alloc] init];
      sectionMoves = [[NSMutableDictionary alloc] init];
      removed = [[NSMutableSet alloc] init];
      inserted = [[NSMutableSet alloc] init];
      reloads = [[NSMutableSet alloc] init];
      moves = [[NSMutableDictionary alloc] init];
    }
  return self;
}

- (void) dealloc
{
  RELEASE(removedSections);
  RELEASE(insertedSections);
  RELEASE(reloadSections);
  RELEASE(sectionMoves);
  RELEASE(removed);
  RELEASE(inserted);
  RELEASE(reloads);
  RELEASE(moves);
  if (completion != NULL)
    {
      Block_release(completion);
    }
  DEALLOC;
}

- (void) _gsListAnimationDidFinish
{
  CALL_BLOCK(completion, YES);
}

- (void) _gsListAnimationDidStop
{
  CALL_BLOCK(completion, NO);
}

@end

/* Only populated during the synchronous updates callback. */
static NSMapTable *collectionBatches;

@interface NSCollectionView (CollectionViewInternalPrivate)

- (void) _gsRemapItems: (NSDictionary *)oldPaths
              sections: (NSDictionary *)destinations
             animation: (GSListAnimation *)animation;
- (void) _initDefaults;
- (void) _resetItemSize;
- (void) _removeItemsViews;
- (NSInteger) _indexAtPoint: (NSPoint)point;

- (NSRect) _frameForRowOfItemAtIndex: (NSUInteger)theIndex;
- (NSRect) _frameForRowsAroundItemAtIndex: (NSUInteger)theIndex;
- (NSRect) _frameForRowOfItemAtIndexPath: (NSIndexPath *)theIndex;
- (NSRect) _frameForRowsAroundItemAtIndexPath: (NSIndexPath *)theIndex;

- (void) _modifySelectionWithNewIndex: (NSUInteger)anIndex
			    direction: (int)aDirection
			       expand: (BOOL)shouldExpand;

- (void) _modifySelectionWithNewIndexPath: (NSIndexPath *)anIndex
				direction: (int)aDirection
				   expand: (BOOL)shouldExpand;

- (void) _moveDownAndExpandSelection: (BOOL)shouldExpand;
- (void) _moveUpAndExpandSelection: (BOOL)shouldExpand;
- (void) _moveLeftAndExpandSelection: (BOOL)shouldExpand;
- (void) _moveRightAndExpandSelection: (BOOL)shouldExpand;

- (BOOL) _writeItemsAtIndexes: (NSIndexSet *)indexes
		 toPasteboard: (NSPasteboard *)pasteboard;

- (BOOL) _writeItemsAtIndexPaths: (NSSet *)indexes
		    toPasteboard: (NSPasteboard *)pasteboard;

- (BOOL) _startDragOperationWithEvent: (NSEvent*)event
			 clickedIndex: (NSUInteger)index;

- (BOOL) _startDragOperationWithEvent: (NSEvent*)event
		     clickedIndexPath: (NSIndexPath *)index;

- (void) _selectWithEvent: (NSEvent *)theEvent
		    index: (NSUInteger)index;

- (void) _selectWithEvent: (NSEvent *)theEvent
		indexPath: (NSIndexPath *)indexPath;

- (void) _updateSelectionIndexPaths;
- (void) _updateSelectionIndexes;

@end

// Private class to track items so that we do not need to maintain multiple maps
// or manually track items
@interface _GSCollectionViewItemTrackingView : NSView
{
  NSCollectionViewItem *_item; // weak reference to the item...
  NSCollectionView *_collectionView; // weak reference to the CV
  NSIndexPath *_indexPath;
}

- (void) setIndexPath: (NSIndexPath *)p;
- (NSIndexPath *) indexPath;

- (void) setItem: (NSCollectionViewItem *)i;
- (NSCollectionViewItem *) item;

- (void) setCollectionView: (NSCollectionView *)cv;
- (NSCollectionView *) collectionView;

@end


@implementation _GSCollectionViewItemTrackingView : NSView

- (void) setIndexPath: (NSIndexPath *)p
{
  ASSIGN(_indexPath, p);
}

- (void) dealloc
{
  RELEASE(_indexPath);
  DEALLOC;
}

- (NSIndexPath *) indexPath
{
  return _indexPath;
}

- (void) setItem: (NSCollectionViewItem *)i
{
  _item = i; // weak
}

- (NSCollectionViewItem *) item
{
  return _item;
}

- (void) setCollectionView: (NSCollectionView *) cv
{
  _collectionView = cv; // weak
}

- (NSCollectionView *) collectionView
{
  return _collectionView;
}

- (void) mouseDown: (NSEvent *)theEvent
{
  NSPoint initialLocation = [theEvent locationInWindow];
  // NSPoint location = [self convertPoint: initialLocation fromView: nil];
  NSEvent *lastEvent = theEvent;
  BOOL done = NO;
  NSUInteger eventMask = (NSLeftMouseUpMask
			  | NSLeftMouseDownMask
			  | NSLeftMouseDraggedMask
			  | NSPeriodicMask);
  NSDate *distantFuture = [NSDate distantFuture];

  while (!done)
    {
      lastEvent = [NSApp nextEventMatchingMask: eventMask
				     untilDate: distantFuture
					inMode: NSEventTrackingRunLoopMode
				       dequeue: YES];

      NSEventType eventType = [lastEvent type];
      NSPoint mouseLocationWin = [lastEvent locationInWindow];
      switch (eventType)
	{
	case NSLeftMouseDown:
	  break;
	case NSLeftMouseDragged:
	  if (fabs(mouseLocationWin.x - initialLocation.x) >= 2
	      || fabs(mouseLocationWin.y - initialLocation.y) >= 2)
	    {
	      if ([_collectionView _startDragOperationWithEvent: theEvent
					       clickedIndexPath: _indexPath])
		{
		  done = YES;
		}
	    }
	  break;
	case NSLeftMouseUp:
	  [_collectionView _selectWithEvent: theEvent indexPath: _indexPath];
	  done = YES;
	  break;
	default:
	  done = NO;
	  break;
	}
    }

  [[_item view] mouseDown: theEvent];
}

@end

@implementation NSCollectionView

//
// Class methods
//
+ (void) initialize
{
  if (self == [NSCollectionView class])
    {
      _placeholderItem = @"Placeholder";
      [self exposeBinding: NSContentBinding];
      [self setVersion: 1];
    }
}

- (id) initWithFrame: (NSRect)frame
{
  if ((self = [super initWithFrame:frame]))
    {
      [self _initDefaults];
    }
  return self;
}

- (void) _updateSelectionIndexPaths
{
  NSMutableSet *indexPathsSet = [NSMutableSet set];
  NSUInteger currentIndex = [_selectionIndexes firstIndex];

  while (currentIndex != NSNotFound)
    {
      [indexPathsSet addObject: [NSIndexPath indexPathForRow: currentIndex
						   inSection: 0]];
      currentIndex = [_selectionIndexes indexGreaterThanIndex: currentIndex];
    }

  ASSIGN(_selectionIndexPaths, indexPathsSet);
}

- (void) _updateSelectionIndexes
{
  NSMutableIndexSet *indexSet = [NSMutableIndexSet indexSet];

  FOR_IN(NSIndexPath*, indexPath, _selectionIndexPaths)
    {
      if ([indexPath section] != 0)
	{
	  GSOnceMLog(@"Warning - NSCollectionView: section is !=0 when converting from selectionIndexPaths to selectionIndexes");
	}

      [indexSet addIndex: [indexPath item]];
    }
  END_FOR_IN(_selectionIndexPaths);

  ASSIGN(_selectionIndexes, indexSet);
}

- (void) dealloc
{
  DESTROY (_content);
  DESTROY (_collectionViewLayout);

  // FIXME: Not clear if we should destroy the top-level item "itemPrototype" loaded in the nib file.
  DESTROY (itemPrototype);

  DESTROY (_backgroundColors);
  DESTROY (_selectionIndexes);
  DESTROY (_selectionIndexPaths);
  DESTROY (_items);

  // Managing items.
  DESTROY(_visibleItems);
  DESTROY(_visibleSupplementaryViews);
  DESTROY(_indexPathsForSupplementaryElementsOfKind);
  DESTROY(_itemsToAttributes);
  DESTROY(_itemsToIndexPaths);
  DESTROY(_indexPathsToItems);

  // Registered nib/class
  DESTROY(_registeredNibs);
  DESTROY(_registeredClasses);

  //DESTROY (_mouseDownEvent);
  [super dealloc];
}

-(void) _initDefaults
{
  _itemSize = NSMakeSize(0, 0);
  _tileWidth = -1.0;
  _draggingSourceOperationMaskForLocal = NSDragOperationGeneric | NSDragOperationMove | NSDragOperationCopy;
  _draggingSourceOperationMaskForRemote = NSDragOperationGeneric | NSDragOperationMove | NSDragOperationCopy;

  [self _resetItemSize];
  _content = [[NSArray alloc] init];
  _items = [[NSMutableArray alloc] init];
  _selectionIndexes = [[NSIndexSet alloc] init];
  _selectionIndexPaths = [[NSSet alloc] init];
  _allowsEmptySelection = YES;
  _backgroundColors = [[NSArray alloc] initWithObjects:
    [NSColor controlBackgroundColor], nil];
  _draggingOnIndex = NSNotFound;

  // 10.11 variables

  // Managing items.
  _visibleItems = [[NSMutableArray alloc] init];
  _visibleSupplementaryViews = [[NSMutableDictionary alloc] init];
  _indexPathsForSupplementaryElementsOfKind = [[NSMutableSet alloc] init];
  _itemsToAttributes = RETAIN([NSMapTable strongToStrongObjectsMapTable]);
  _itemsToIndexPaths = RETAIN([NSMapTable strongToStrongObjectsMapTable]);
  _indexPathsToItems = RETAIN([NSMapTable strongToStrongObjectsMapTable]);

  // Registered nib/class
  _registeredNibs = RETAIN([NSMapTable strongToStrongObjectsMapTable]);
  _registeredClasses = RETAIN([NSMapTable strongToStrongObjectsMapTable]);

  _allowReload = YES;
}

- (void) _resetItemSize
{
  if (itemPrototype && ([itemPrototype view] != nil))
    {
      _itemSize = [[itemPrototype view] frame].size;
      _minItemSize = NSMakeSize (_itemSize.width, _itemSize.height);
      _maxItemSize = NSMakeSize (_itemSize.width, _itemSize.height);
    }
  else
    {
      // FIXME: This is just arbitrary.
      // What are we suppose to do when we don't have a prototype?
      _itemSize = NSMakeSize(120.0, 100.0);
      _minItemSize = NSMakeSize(120.0, 100.0);
      _maxItemSize = NSMakeSize(120.0, 100.0);
    }
}

- (void) drawRect: (NSRect)dirtyRect
{
  // TODO: Implement "use Alternating Colors"
  if (_backgroundColors && [_backgroundColors count] > 0)
    {
      NSColor *bgColor = [_backgroundColors objectAtIndex: 0];
      [bgColor set];
      NSRectFill(dirtyRect);
    }

  NSPoint origin = dirtyRect.origin;
  NSSize size = dirtyRect.size;
  NSPoint oppositeOrigin = NSMakePoint (origin.x + size.width, origin.y + size.height);

  NSInteger firstIndexInRect = MAX(0, [self _indexAtPoint: origin]);
  // I had to extract these values from the macro to get it
  // working correctly.
  NSInteger index = [self _indexAtPoint: oppositeOrigin];
  NSInteger last = [_items count] - 1;
  NSInteger lastIndexInRect = MIN(last, index);

  for (index = firstIndexInRect; index <= lastIndexInRect; index++)
    {
      // Calling itemAtIndex: will eventually instantiate the collection view item,
      // if it hasn't been done already.
      NSCollectionViewItem *collectionItem = [self itemAtIndex: index];
      NSView *view = [collectionItem view];
      [view setFrame: [self frameForItemAtIndex: index]];
    }
}

- (BOOL) isFlipped
{
  return YES;
}

- (BOOL) allowsMultipleSelection
{
  return _allowsMultipleSelection;
}

- (void) setAllowsMultipleSelection: (BOOL)flag
{
  _allowsMultipleSelection = flag;
}

- (NSArray *) backgroundColors
{
  return _backgroundColors;
}

- (void) setBackgroundColors: (NSArray *)colors
{
  _backgroundColors = [colors copy];
  [self setNeedsDisplay: YES];
}

- (NSArray *) content
{
  return _content;
}

- (void) setContent: (NSArray *)content
{
  NSInteger i;

  ASSIGN(_content, content);
  [self _removeItemsViews];

  RELEASE (_items);
  _items = [[NSMutableArray alloc] initWithCapacity: [_content count]];

  for (i = 0; i < [_content count]; i++)
    {
      [_items addObject: _placeholderItem];
    }

  if (!itemPrototype)
    {
      return;
    }
  else
    {
      [self _resetItemSize];
      // Force recalculation of each item's frame
      _itemSize = _minItemSize;
      _tileWidth = -1.0;
      [self tile];
    }
}

- (id < NSCollectionViewDelegate >) delegate
{
  return _delegate;
}

- (void) setDelegate: (id < NSCollectionViewDelegate >)aDelegate
{
  _delegate = aDelegate;
}

- (NSCollectionViewItem *) itemPrototype
{
  return itemPrototype;
}

- (void) setItemPrototype: (NSCollectionViewItem *)prototype
{
  ASSIGN(itemPrototype, prototype);
  [self _resetItemSize];
}

- (CGFloat) verticalMargin
{
  return _verticalMargin;
}

- (void) setVerticalMargin: (CGFloat)margin
{
  if (_verticalMargin == margin)
    return;

  _verticalMargin = margin;
  [self tile];
}

- (NSSize) maxItemSize
{
  return _maxItemSize;
}

- (void) setMaxItemSize: (NSSize)size
{
  if (NSEqualSizes(_maxItemSize, size))
    return;

  _maxItemSize = size;
  [self tile];
}

- (NSUInteger) maxNumberOfColumns
{
  return _maxNumberOfColumns;
}

- (void) setMaxNumberOfColumns: (NSUInteger)number
{
  _maxNumberOfColumns = number;
}

- (NSUInteger) maxNumberOfRows
{
  return _maxNumberOfRows;
}

- (void) setMaxNumberOfRows: (NSUInteger)number
{
  _maxNumberOfRows = number;
}

- (NSSize) minItemSize
{
  return _minItemSize;
}

- (void) setMinItemSize: (NSSize)size
{
  if (NSEqualSizes(_minItemSize, size))
    return;

  _minItemSize = size;
  [self tile];
}

- (BOOL) isSelectable
{
  return _isSelectable;
}

- (void) setSelectable: (BOOL)flag
{
  _isSelectable = flag;
  if (!_isSelectable)
    {
      NSInteger index = -1;
      while ((index = [_selectionIndexes indexGreaterThanIndex: index]) != NSNotFound)
	{
	  id item = [_items objectAtIndex: index];
	  if ([item respondsToSelector: @selector(setSelected:)])
	    {
	      [item setSelected: NO];
	    }
	}

      FOR_IN(NSIndexPath*, i, _selectionIndexPaths)
	{
	  id item = [self itemAtIndexPath: i];
	  if ([item respondsToSelector: @selector(setSelected:)])
	    {
	      [item setSelected: NO];
	    }
	}
      END_FOR_IN(_selectionIndexPaths);
    }
}

- (NSSet *) selectionIndexPaths
{
  return _selectionIndexPaths;
}

- (void) setSelectionIndexPaths: (NSSet *)paths
{
  NSSet *indexPaths = paths;

  if (!_isSelectable)
    {
      return;
    }

  if ([_selectionIndexPaths isEqual: indexPaths])
    {
      return;
    }
  else
    {
      ASSIGN(_selectionIndexPaths, indexPaths);
    }


  if ([_delegate respondsToSelector: @selector(collectionView:shouldSelectItemsAtIndexPaths:)])
    {
      indexPaths = [_delegate collectionView: self
			      shouldSelectItemsAtIndexPaths: indexPaths];
    }

  // First unselect all of the items
  FOR_IN(id, item, _visibleItems)
    {
      if ([item respondsToSelector: @selector(setSelected:)])
	{
	  [item setSelected: NO];
	}
    }
  END_FOR_IN(_visibleItems);

  // Now select all that are selected
  FOR_IN(NSIndexPath*, p, indexPaths)
    {
      id item = [self itemAtIndexPath: p];
      if ([item respondsToSelector: @selector(setSelected:)])
	{
	  [item setSelected: YES];
	}
    }
  END_FOR_IN(indexPaths);

  if ([_delegate respondsToSelector: @selector(collectionView:didSelectItemsAtIndexPaths:)])
    {
      [_delegate collectionView: self didSelectItemsAtIndexPaths: indexPaths];
    }

  [self _updateSelectionIndexes];
}

- (NSIndexSet *) selectionIndexes
{
  return _selectionIndexes;
}

- (void) setSelectionIndexes: (NSIndexSet *)indexes
{
  if (!_isSelectable)
    {
      return;
    }

  if (![_selectionIndexes isEqual: indexes])
    {
      ASSIGN(_selectionIndexes, indexes);
    }

  NSUInteger index = 0;
  while (index < [_items count])
    {
      id item = [_items objectAtIndex: index];
      if ([item respondsToSelector: @selector(setSelected:)])
	{
	  [item setSelected: NO];
	}
      index++;
    }

  index = -1;
  while ((index = [_selectionIndexes indexGreaterThanIndex: index]) !=
	 NSNotFound)
    {
      if (index >= [_items count])
	{
	  break;
	}

      id item = [_items objectAtIndex: index];
      if ([item respondsToSelector: @selector(setSelected:)])
	{
	  [item setSelected: YES];
	}
    }

  [self _updateSelectionIndexPaths];
}

- (NSCollectionViewLayout *) collectionViewLayout
{
  return _collectionViewLayout;
}

- (void) setCollectionViewLayout: (NSCollectionViewLayout *)layout
{
  if (_collectionViewLayout != layout)
    {
      ASSIGN(_collectionViewLayout, layout);

      [_collectionViewLayout setCollectionView: self]; // weak reference
      [self reloadData];
    }
}

- (NSRect) frameForItemAtIndex: (NSUInteger)theIndex
{
  NSRect itemFrame = NSMakeRect (0,0,0,0);
  NSInteger index;
  NSUInteger count = [_items count];
  CGFloat x = 0;
  CGFloat y = -_itemSize.height;

  if (_maxNumberOfColumns > 0 && _maxNumberOfRows > 0)
    {
      count = MIN(count, _maxNumberOfColumns * _maxNumberOfRows);
    }

  for (index = 0; index < count; ++index)
    {
      if (index % _numberOfColumns == 0)
	{
	  x = _horizontalMargin;
	  y += _verticalMargin + _itemSize.height;
	}

      if (index == theIndex)
	{
	  NSInteger draggingOffset = 0;

	  if (_draggingOnIndex != NSNotFound)
	    {
	      NSInteger draggingOnRow = (_draggingOnIndex / _numberOfColumns);
	      NSInteger currentIndexRow = (theIndex / _numberOfColumns);

	      if (draggingOnRow == currentIndexRow)
		{
		  if (index < _draggingOnIndex)
		    {
		      draggingOffset = -20;
		    }
		  else
		    {
		      draggingOffset = 20;
		    }
		}
	    }
	  itemFrame = NSMakeRect ((x + draggingOffset), y, _itemSize.width, _itemSize.height);
	  break;
	}

      x += _itemSize.width + _horizontalMargin;
    }
    if(_maxNumberOfColumns == 1) {
      itemFrame.size.width = self.frame.size.width;
    }
  return itemFrame;
}

- (NSRect) _frameForRowOfItemAtIndex: (NSUInteger)theIndex
{
  NSRect itemFrame = [self frameForItemAtIndex: theIndex];

  return NSMakeRect (0, itemFrame.origin.y, [self bounds].size.width, itemFrame.size.height);
}

// Returns the frame of an item's row with the row above and the row below
- (NSRect) _frameForRowsAroundItemAtIndex: (NSUInteger)theIndex
{
  NSRect itemRowFrame = [self _frameForRowOfItemAtIndex: theIndex];
  CGFloat y = MAX (0, itemRowFrame.origin.y - itemRowFrame.size.height);
  CGFloat height = MIN (itemRowFrame.size.height * 3, [self bounds].size.height);

  return NSMakeRect(0, y, itemRowFrame.size.width, height);
}

- (NSCollectionViewItem *) itemAtIndex: (NSUInteger)index
{
  id item = [_items objectAtIndex: index];

  if (item == _placeholderItem)
    {
      item = [self newItemForRepresentedObject: [_content objectAtIndex: index]];
      [_items replaceObjectAtIndex: index withObject: item];
      if ([[self selectionIndexes] containsIndex: index])
	{
	  [item setSelected: YES];
	}
      [self addSubview: [item view]];
      RELEASE(item);
    }
  return item;
}

- (NSCollectionViewItem *) newItemForRepresentedObject: (id)object
{
  NSCollectionViewItem *collectionItem = nil;
  if (itemPrototype)
    {
      collectionItem = [itemPrototype copy];
      [collectionItem setRepresentedObject: object];
    }
  return collectionItem;
}

- (void) _removeItemsViews
{
  if (!_items)
    return;

  NSUInteger count = [_items count];

  while (count--)
    {
      id item = [_items objectAtIndex: count];

      if ([item respondsToSelector: @selector(view)])
	{
	  [[item view] removeFromSuperview];
	  [item setSelected: NO];
	}
    }
}

- (void) tile
{
  // TODO: - Animate items, Add Fade-in/Fade-out (as in Cocoa)
  //       - Put the tiling on a delay
  if (_collectionViewLayout)
    {
      [self reloadData];
      return;
    }

  if (!_items)
    return;

  CGFloat width = [self bounds].size.width;

  if (width == _tileWidth)
    return;

  NSSize itemSize = NSMakeSize(_minItemSize.width, _minItemSize.height);

  _numberOfColumns = MAX(1.0, floor(width / itemSize.width));

  if (_maxNumberOfColumns > 0)
    {
      _numberOfColumns = MIN(_maxNumberOfColumns, _numberOfColumns);
    }

  if (_numberOfColumns == 0)
    {
      _numberOfColumns = 1;
    }

  CGFloat remaining = width - _numberOfColumns * itemSize.width;

  if (remaining > 0 && itemSize.width < _maxItemSize.width)
    {
      itemSize.width = MIN(_maxItemSize.width, itemSize.width +
			   floor(remaining / _numberOfColumns));
    }

  if (_maxNumberOfColumns == 1 && itemSize.width <
      _maxItemSize.width && itemSize.width < width)
    {
      itemSize.width = MIN(_maxItemSize.width, width);
    }

  if (!NSEqualSizes(_itemSize, itemSize))
    {
      _itemSize = itemSize;
    }

  NSInteger index;
  NSUInteger count = [_items count];

  if (_maxNumberOfColumns > 0 && _maxNumberOfRows > 0)
    {
      count = MIN(count, _maxNumberOfColumns * _maxNumberOfRows);
    }

  _horizontalMargin = floor((width - _numberOfColumns * itemSize.width) /
			    (_numberOfColumns + 1));
  CGFloat y = -itemSize.height;

  for (index = 0; index < count; ++index)
    {
      if (index % _numberOfColumns == 0)
	{
	  y += _verticalMargin + itemSize.height;
	}
    }

  id superview = [self superview];
  CGFloat proposedHeight = y + itemSize.height + _verticalMargin;
  if ([superview isKindOfClass: [NSClipView class]])
    {
      NSSize superviewSize = [superview bounds].size;
      proposedHeight = MAX(superviewSize.height, proposedHeight);
    }

  _tileWidth = width;
  [self setFrameSize: NSMakeSize(width, proposedHeight)];
  [self setNeedsDisplay: YES];
}

- (void) resizeSubviewsWithOldSize: (NSSize)aSize
{
  NSSize currentSize = [self frame].size;
  if (!NSEqualSizes(currentSize, aSize))
    {
      [self tile];
    }
}

- (id) initWithCoder: (NSCoder *)aCoder
{
  self = [super initWithCoder:aCoder];

  if (self)
    {
      [self _initDefaults];
      if ([aCoder allowsKeyedCoding])
	{
	  if ([aCoder containsValueForKey: NSCollectionViewMinItemSizeKey])
	    {
	      _minItemSize = [aCoder decodeSizeForKey: NSCollectionViewMinItemSizeKey];
	    }

	  if ([aCoder containsValueForKey: NSCollectionViewMaxItemSizeKey])
	    {
	      _maxItemSize = [aCoder decodeSizeForKey: NSCollectionViewMaxItemSizeKey];
	    }

	  if ([aCoder containsValueForKey: NSCollectionViewMaxNumberOfRowsKey])
	    {
	      _maxNumberOfRows = [aCoder decodeIntForKey: NSCollectionViewMaxNumberOfRowsKey];
	    }

	  if ([aCoder containsValueForKey: NSCollectionViewMaxNumberOfColumnsKey])
	    {
	      _maxNumberOfColumns = [aCoder decodeIntForKey: NSCollectionViewMaxNumberOfColumnsKey];
	    }

	  //_verticalMargin = [aCoder decodeFloatForKey: NSCollectionViewVerticalMarginKey];

	  if ([aCoder containsValueForKey: NSCollectionViewSelectableKey])
	    {
	      _isSelectable = [aCoder decodeBoolForKey: NSCollectionViewSelectableKey];
	    }

	  if ([aCoder containsValueForKey: NSCollectionViewAllowsMultipleSelectionKey])
	    {
	      _allowsMultipleSelection = [aCoder decodeBoolForKey: NSCollectionViewAllowsMultipleSelectionKey];
	    }

	  if ([aCoder containsValueForKey: NSCollectionViewBackgroundColorsKey])
	    {
	      [self setBackgroundColors: [aCoder decodeObjectForKey: NSCollectionViewBackgroundColorsKey]];
	    }

	  if ([aCoder containsValueForKey: NSCollectionViewLayoutKey])
	    {
	      [self setCollectionViewLayout: [aCoder decodeObjectForKey: NSCollectionViewLayoutKey]];
	    }
	}
      else
	{
	  int version = [aCoder versionForClassName: @"NSCollectionView"];

	  _minItemSize = [aCoder decodeSize];
	  _maxItemSize = [aCoder decodeSize];
	  decode_NSUInteger(aCoder, &_maxNumberOfRows);
	  decode_NSUInteger(aCoder, &_maxNumberOfColumns);
	  [aCoder decodeValueOfObjCType: @encode(BOOL) at: &_isSelectable];
	  [self setBackgroundColors: [aCoder decodeObject]]; // decode color...

	  if (version > 0)
	    {
	      [self setCollectionViewLayout: [aCoder decodeObject]];
	    }
	}

      if (NSEqualSizes(_minItemSize, NSZeroSize))
	{
	  _minItemSize = NSMakeSize(10.0, 10.0);
	}


      if (NSEqualSizes(_maxItemSize, NSZeroSize))
	{
	  _maxItemSize = NSMakeSize(100.0, 100.0);
	}
    }

  return self;
}

- (void) encodeWithCoder: (NSCoder *)aCoder
{
  [super encodeWithCoder: aCoder];
  if ([aCoder allowsKeyedCoding])
    {
      if (!NSEqualSizes(_minItemSize, NSMakeSize(0, 0)))
	{
	  [aCoder encodeSize: _minItemSize forKey: NSCollectionViewMinItemSizeKey];
	}

      if (!NSEqualSizes(_maxItemSize, NSMakeSize(0, 0)))
	{
	  [aCoder encodeSize: _maxItemSize forKey: NSCollectionViewMaxItemSizeKey];
	}

      [aCoder encodeInt: _maxNumberOfRows
		 forKey: NSCollectionViewMaxNumberOfRowsKey];
      [aCoder encodeInt: _maxNumberOfColumns
		 forKey: NSCollectionViewMaxNumberOfColumnsKey];

      [aCoder encodeBool: _isSelectable
		  forKey: NSCollectionViewSelectableKey];
      [aCoder encodeBool: _allowsMultipleSelection
		  forKey: NSCollectionViewAllowsMultipleSelectionKey];

      //[aCoder encodeCGFloat: _verticalMargin forKey: NSCollectionViewVerticalMarginKey];
      [aCoder encodeObject: _backgroundColors
		    forKey: NSCollectionViewBackgroundColorsKey];

      [aCoder encodeObject: _collectionViewLayout
		    forKey: NSCollectionViewLayoutKey];
    }
  else
    {
      [aCoder encodeSize: _minItemSize];
      [aCoder encodeSize: _maxItemSize];
      encode_NSUInteger(aCoder, &_maxNumberOfRows);
      encode_NSUInteger(aCoder, &_maxNumberOfColumns);
      [aCoder encodeValueOfObjCType: @encode(BOOL) at: &_isSelectable];
      [aCoder encodeObject: [self backgroundColors]]; // encode color...
      [aCoder encodeObject: [self collectionViewLayout]];
    }
}

- (void) mouseDown: (NSEvent *)theEvent
{
  NSPoint initialLocation = [theEvent locationInWindow];
  NSPoint location = [self convertPoint: initialLocation fromView: nil];
  NSEvent *lastEvent = theEvent;
  BOOL done = NO;
  NSUInteger eventMask = (NSLeftMouseUpMask
			  | NSLeftMouseDownMask
			  | NSLeftMouseDraggedMask
			  | NSPeriodicMask);
  NSDate *distantFuture = [NSDate distantFuture];

  if (_collectionViewLayout)
    {
      [self hitTest: initialLocation]; // resets selection so one click touches the tracking view.
    }
  else
    {
      NSInteger index = [self _indexAtPoint: location];

      while (!done)
	{
	  lastEvent = [NSApp nextEventMatchingMask: eventMask
					 untilDate: distantFuture
					    inMode: NSEventTrackingRunLoopMode
					   dequeue: YES];
	  NSEventType eventType = [lastEvent type];
	  NSPoint mouseLocationWin = [lastEvent locationInWindow];
	  switch (eventType)
	    {
	    case NSLeftMouseDown:
	      break;
	    case NSLeftMouseDragged:
	      if (fabs(mouseLocationWin.x - initialLocation.x) >= 2
		  || fabs(mouseLocationWin.y - initialLocation.y) >= 2)
		{
		  if ([self _startDragOperationWithEvent: theEvent clickedIndex: index])
		    {
		      done = YES;
		    }
		}
	      break;
	    case NSLeftMouseUp:
	      [self _selectWithEvent: theEvent index: index];
	      done = YES;
	      break;
	    default:
	      done = NO;
	      break;
	    }
	}
    }
}

- (void) _selectWithEvent: (NSEvent *)theEvent index: (NSUInteger)index
{
  NSMutableIndexSet *currentIndexSet = [[NSMutableIndexSet alloc] initWithIndexSet: [self selectionIndexes]];

  if (_isSelectable && (index < [_items count]))
    {
      if (_allowsMultipleSelection
	  && (([theEvent modifierFlags] & NSControlKeyMask)
	      || ([theEvent modifierFlags] & NSShiftKeyMask)))
	{
	  if ([theEvent modifierFlags] & NSControlKeyMask)
	    {
	      if ([currentIndexSet containsIndex: index])
		{
		  [currentIndexSet removeIndex: index];
		}
	      else
		{
		  [currentIndexSet addIndex: index];
		}
	      [self setSelectionIndexes: currentIndexSet];
	    }
	  else if ([theEvent modifierFlags] & NSShiftKeyMask)
	    {
	      NSUInteger firstSelectedIndex = [currentIndexSet firstIndex];
	      NSRange selectedRange;

	      if (firstSelectedIndex == NSNotFound)
		{
		  selectedRange = NSMakeRange(index, index);
		}
	      else if (index < firstSelectedIndex)
		{
		  selectedRange = NSMakeRange(index, (firstSelectedIndex - index + 1));
		}
	      else
		{
		  selectedRange = NSMakeRange(firstSelectedIndex, (index - firstSelectedIndex + 1));
		}
	      [currentIndexSet addIndexesInRange: selectedRange];
	      [self setSelectionIndexes: currentIndexSet];
	    }
	}
      else
	{
	  [self setSelectionIndexes: [NSIndexSet indexSetWithIndex: index]];
	}
      [[self window] makeFirstResponder: self];
    }
  else
    {
      [self setSelectionIndexes: [NSIndexSet indexSet]];
    }
  RELEASE (currentIndexSet);
}

- (NSInteger) _indexAtPoint: (NSPoint)point
{
  NSInteger row = floor(point.y / (_itemSize.height + _verticalMargin));
  NSInteger column = floor(point.x / (_itemSize.width + _horizontalMargin));
  return (column + (row * _numberOfColumns));
}

- (void) _selectWithEvent: (NSEvent *)theEvent indexPath: (NSIndexPath *)index
{
  NSMutableSet *currentSet = [[NSMutableSet alloc] initWithSet: [self selectionIndexPaths]];

  if (_isSelectable)
    {
      if (_allowsMultipleSelection
	  && (([theEvent modifierFlags] & NSControlKeyMask)
	      || ([theEvent modifierFlags] & NSShiftKeyMask)))
	{
	  if ([theEvent modifierFlags] & NSControlKeyMask)
	    {
	      if ([currentSet containsObject: index])
		{
		  [currentSet removeObject: index];
		}
	      else
		{
		  [currentSet addObject: index];
		}
	      [self setSelectionIndexPaths: currentSet];
	    }
	  else if ([theEvent modifierFlags] & NSShiftKeyMask)
	    {
	      // TODO: Implement multiple selection logic
	      [self setSelectionIndexPaths: currentSet];
	    }
	}
      else
	{
	  [self setSelectionIndexPaths: [NSSet setWithObject: index]];
	}
      [[self window] makeFirstResponder: self];
    }
  else
    {
      [self setSelectionIndexPaths: [NSSet set]];
    }

  RELEASE (currentSet);
}

- (BOOL) acceptsFirstResponder
{
  return YES;
}

/* MARK: Keyboard Interaction */

- (void) keyDown: (NSEvent *)theEvent
{
  [self interpretKeyEvents: [NSArray arrayWithObject: theEvent]];
}

-(void) moveUp: (id)sender
{
  [self _moveUpAndExpandSelection: NO];
}

-(void) moveUpAndModifySelection: (id)sender
{
  [self _moveUpAndExpandSelection: YES];
}

- (void) _moveUpAndExpandSelection: (BOOL)shouldExpand
{
  NSInteger index = [[self selectionIndexes] firstIndex];
  if (index != NSNotFound && index >= _numberOfColumns)
    {
      [self _modifySelectionWithNewIndex: index - _numberOfColumns
			       direction: -1
				  expand: shouldExpand];
    }
}

-(void) moveDown: (id)sender
{
  [self _moveDownAndExpandSelection: NO];
}

-(void) moveDownAndModifySelection: (id)sender
{
  [self _moveDownAndExpandSelection: YES];
}

-(void) _moveDownAndExpandSelection: (BOOL)shouldExpand
{
  NSInteger index = [[self selectionIndexes] lastIndex];
  if (index != NSNotFound && (index + _numberOfColumns) < [_items count])
    {
      [self _modifySelectionWithNewIndex: index + _numberOfColumns
			       direction: 1
				  expand: shouldExpand];
    }
}

-(void) moveLeft: (id)sender
{
  [self _moveLeftAndExpandSelection: NO];
}

-(void) moveLeftAndModifySelection: (id)sender
{
  [self _moveLeftAndExpandSelection: YES];
}

-(void) moveBackwardAndModifySelection: (id)sender
{
  [self _moveLeftAndExpandSelection: YES];
}

-(void) _moveLeftAndExpandSelection: (BOOL)shouldExpand
{
  NSUInteger index = [[self selectionIndexes] firstIndex];
  if (index != NSNotFound && index != 0)
    {
      [self _modifySelectionWithNewIndex: index - 1 direction: -1 expand: shouldExpand];
    }
}

-(void) moveRight: (id)sender
{
  [self _moveRightAndExpandSelection: NO];
}

-(void) moveRightAndModifySelection: (id)sender
{
  [self _moveRightAndExpandSelection: YES];
}

-(void) moveForwardAndModifySelection: (id)sender
{
  [self _moveRightAndExpandSelection: YES];
}

-(void) _moveRightAndExpandSelection: (BOOL)shouldExpand
{
  NSUInteger index = [[self selectionIndexes] lastIndex];
  if (index != NSNotFound && index != ([_items count] - 1))
    {
      [self _modifySelectionWithNewIndex: index + 1 direction: 1 expand: shouldExpand];
    }
}

- (void) _modifySelectionWithNewIndex: (NSUInteger)anIndex
			    direction: (int)aDirection
			       expand: (BOOL)shouldExpand
{
  anIndex = MIN(MAX(anIndex, 0), [_items count] - 1);

  if (_allowsMultipleSelection && shouldExpand)
    {
      NSMutableIndexSet *newIndexSet = [[NSMutableIndexSet alloc] initWithIndexSet: _selectionIndexes];
      NSUInteger firstIndex = [newIndexSet firstIndex];
      NSUInteger lastIndex = [newIndexSet lastIndex];
      if (aDirection == -1)
	{
	  [newIndexSet addIndexesInRange:NSMakeRange (anIndex, firstIndex - anIndex + 1)];
	}
      else
	{
	  [newIndexSet addIndexesInRange:NSMakeRange (lastIndex, anIndex - lastIndex + 1)];
	}
      [self setSelectionIndexes: newIndexSet];
      RELEASE (newIndexSet);
    }
  else
    {
      [self setSelectionIndexes: [NSIndexSet indexSetWithIndex: anIndex]];
    }

  [self scrollRectToVisible: [self frameForItemAtIndex: anIndex]];
}


/* MARK: Drag & Drop */

-(NSDragOperation) draggingSourceOperationMaskForLocal: (BOOL)isLocal
{
  if (isLocal)
    {
      return _draggingSourceOperationMaskForLocal;
    }
  else
    {
      return _draggingSourceOperationMaskForRemote;
    }
}

-(void) setDraggingSourceOperationMask: (NSDragOperation)mask
			      forLocal: (BOOL)isLocal
{
  if (isLocal)
    {
      _draggingSourceOperationMaskForLocal = mask;
    }
  else
    {
      _draggingSourceOperationMaskForRemote = mask;
    }
}

- (BOOL) _startDragOperationWithEvent: (NSEvent*)event
			 clickedIndex: (NSUInteger)index
{
  NSIndexSet *dragIndexes = _selectionIndexes;

  if (![dragIndexes containsIndex: index]
      && (index < [_items count]))
    {
      dragIndexes = [NSIndexSet indexSetWithIndex: index];
    }

  if (![dragIndexes count])
    return NO;

  if (![_delegate respondsToSelector: @selector(collectionView:writeItemsAtIndexes:toPasteboard:)])
    return NO;

  if ([_delegate respondsToSelector: @selector(collectionView:canDragItemsAtIndexes:withEvent:)])
    {
      if (![_delegate collectionView: self
	      canDragItemsAtIndexes: dragIndexes
			  withEvent: event])
	{
	  return NO;
	}
    }

  NSPoint downPoint = [event locationInWindow];
  NSPoint convertedDownPoint = [self convertPoint: downPoint fromView: nil];

  NSPasteboard *pasteboard = [NSPasteboard pasteboardWithName: NSDragPboard];
  if ([self _writeItemsAtIndexes:dragIndexes toPasteboard: pasteboard])
    {
      NSImage *dragImage = [self draggingImageForItemsAtIndexes: dragIndexes
						      withEvent: event
							 offset: NULL];

      [self dragImage: dragImage
		   at: convertedDownPoint
	       offset: NSMakeSize(0,0)
		event: event
	   pasteboard: pasteboard
	       source: self
	    slideBack: YES];

      return YES;
    }
  return NO;
}

- (NSImage *) draggingImageForItemsAtIndexes: (NSIndexSet *)indexes
				   withEvent: (NSEvent *)event
				      offset: (NSPointPointer)dragImageOffset
{
  if ([_delegate respondsToSelector: @selector(collectionView:draggingImageForItemsAtIndexes:withEvent:offset:)])
    {
      return [_delegate collectionView: self
		       draggingImageForItemsAtIndexes: indexes
			    withEvent: event
			       offset: dragImageOffset];
    }
  else
    {
      return [[NSImage alloc] initWithData: [self dataWithPDFInsideRect: [self bounds]]];
    }
}

- (BOOL) _writeItemsAtIndexes: (NSIndexSet *)indexes
		 toPasteboard: (NSPasteboard *)pasteboard
{
  if (![_delegate respondsToSelector: @selector(collectionView:writeItemsAtIndexes:toPasteboard:)])
    {
      return NO;
    }
  else
    {
      return [_delegate collectionView: self
		  writeItemsAtIndexes: indexes
			 toPasteboard: pasteboard];
    }
}

- (void) draggedImage: (NSImage *)image
	      endedAt: (NSPoint)point
	    operation: (NSDragOperation)operation
{
}

- (NSDragOperation) _draggingEnteredOrUpdated: (id<NSDraggingInfo>)sender
{
  NSDragOperation result = NSDragOperationNone;

  if ([_delegate respondsToSelector: @selector(collectionView:validateDrop:proposedIndex:dropOperation:)])
    {
      NSPoint location = [self convertPoint: [sender draggingLocation] fromView: nil];
      NSInteger index = [self _indexAtPoint: location];
      index = (index > [_items count] - 1) ? [_items count] - 1 : index;
      _draggingOnIndex = index;

      NSInteger *proposedIndex = &index;
      NSInteger dropOperationInt = NSCollectionViewDropOn;
      NSCollectionViewDropOperation *dropOperation = &dropOperationInt;

      // TODO: We currently don't do anything with the proposedIndex & dropOperation that
      // may get altered by the delegate.
      result = [_delegate collectionView: self
			   validateDrop: sender
			  proposedIndex: proposedIndex
			  dropOperation: dropOperation];

      if (result == NSDragOperationNone)
	{
	  _draggingOnIndex = NSNotFound;
	}
      [self setNeedsDisplayInRect: [self _frameForRowsAroundItemAtIndex: index]];
    }

  return result;
}

- (NSDragOperation) draggingEntered: (id<NSDraggingInfo>)sender
{
  return [self _draggingEnteredOrUpdated: sender];
}

- (void) draggingExited: (id<NSDraggingInfo>)sender
{
  [self setNeedsDisplayInRect: [self _frameForRowsAroundItemAtIndex: _draggingOnIndex]];
  _draggingOnIndex = NSNotFound;
}

- (NSDragOperation) draggingUpdated: (id<NSDraggingInfo>)sender
{
  return [self _draggingEnteredOrUpdated: sender];
}

- (BOOL) prepareForDragOperation: (id<NSDraggingInfo>)sender
{
  NSPoint location = [self convertPoint: [sender draggingLocation] fromView: nil];
  NSInteger index = [self _indexAtPoint: location];

  _draggingOnIndex = NSNotFound;
  [self setNeedsDisplayInRect: [self _frameForRowsAroundItemAtIndex: index]];
  return YES;
}

- (BOOL) performDragOperation: (id<NSDraggingInfo>)sender
{
  NSPoint location = [self convertPoint: [sender draggingLocation] fromView: nil];
  NSInteger index = [self _indexAtPoint: location];
  index = (index > [_items count] - 1) ? [_items count] - 1 : index;

  BOOL result = NO;
  if ([_delegate respondsToSelector: @selector(collectionView:acceptDrop:index:dropOperation:)])
    {
      // TODO: dropOperation should be retrieved from the validateDrop delegate method.
      result = [_delegate collectionView: self
			     acceptDrop: sender
				  index: index
			  dropOperation: NSCollectionViewDropOn];
    }
  return result;
}

- (BOOL) wantsPeriodicDraggingUpdates
{
  return YES;
}

/* New methods for later versions of macOS */

// 10.11 methods...

/* Locating Items and Views */

- (NSArray *) visibleItems
{
  return _visibleItems;
}

- (NSSet *) indexPathsForVisibleItems
{
  NSMutableSet *result = [NSMutableSet setWithCapacity: [_visibleItems count]];

  FOR_IN(NSCollectionViewItem *, item, _visibleItems)
    {
      NSIndexPath *p = [_itemsToIndexPaths objectForKey: item];
      [result addObject: p];
    }
  END_FOR_IN(_visibleItems);

  return AUTORELEASE([result copy]);
}

- (NSArray *) visibleSupplementaryViewsOfKind: (NSCollectionViewSupplementaryElementKind)elementKind
{
  NSSet *visible =
    [self indexPathsForVisibleSupplementaryElementsOfKind: elementKind];
  NSArray *paths = [[visible allObjects]
    sortedArrayUsingSelector: @selector(compare:)];
  NSMutableArray *views = [NSMutableArray arrayWithCapacity: [paths count]];

  FOR_IN(NSIndexPath *, path, paths)
    {
      [views addObject: [self supplementaryViewForElementKind: elementKind
                                                 atIndexPath: path]];
    }
  END_FOR_IN(paths);
  return views;
}

- (NSSet *) indexPathsForVisibleSupplementaryElementsOfKind: (NSCollectionViewSupplementaryElementKind)elementKind
{
  NSDictionary *byPath = [_visibleSupplementaryViews objectForKey: elementKind];
  NSMutableSet *result = [NSMutableSet set];
  NSArray *paths = [byPath allKeys];
  NSRect visible = [self visibleRect];

  FOR_IN(NSIndexPath *, path, paths)
    {
      NSView *view = [byPath objectForKey: path];

      if (![view isHidden] && NSIntersectsRect([view frame], visible))
        {
          [result addObject: path];
        }
    }
  END_FOR_IN(paths);
  return result;
}

- (NSIndexPath *) indexPathForItem: (NSCollectionViewItem *)item
{
  return [_itemsToIndexPaths objectForKey: item];
}

- (NSIndexPath *) indexPathForItemAtPoint: (NSPoint)point
{
  NSIndexPath *p = nil;
  NSEnumerator *ke = [_itemsToAttributes keyEnumerator];
  NSCollectionViewItem *item = nil;
  BOOL isFlipped = [self isFlipped];

  while ((item = [ke nextObject]) != nil)
    {
      NSCollectionViewLayoutAttributes *attr = [_itemsToAttributes objectForKey: item];

      if (attr != nil)
	{
	  NSRect f = [attr frame];

	  if (NSMouseInRect(point, f, isFlipped))
	    {
	      p = [self indexPathForItem: item];
	      break;
	    }
	}
      else
	{
	  NSLog(@"No attributes found");
	}
    }

  return p;
}

- (NSCollectionViewItem *) itemAtIndexPath: (NSIndexPath *)indexPath
{
  return [_indexPathsToItems objectForKey: indexPath];
}

- (NSView *) supplementaryViewForElementKind: (NSCollectionViewSupplementaryElementKind)elementKind
				 atIndexPath: (NSIndexPath *)indexPath
{
  return [[_visibleSupplementaryViews objectForKey: elementKind]
    objectForKey: indexPath];
}

- (void) scrollToItemsAtIndexPaths: (NSSet *)indexPaths
		    scrollPosition: (NSCollectionViewScrollPosition)scrollPosition
{
}

/* Creating Collection view Items */

- (NSNib *) _nibForClass: (Class)cls
{
  NSNib *nib = nil;

  if (cls != nil)
    {
      NSString *clsName = NSStringFromClass(cls);

      nib = [[NSNib alloc] initWithNibNamed: clsName
				     bundle: [NSBundle bundleForClass: cls]];
      AUTORELEASE(nib);
    }

  return nib;
}

- (void) _instantiateWithItem: (id)item
{
  if ([item view] == nil)
    {
      NSNib *nib = [self _nibForClass: [item class]];

      if (nib != nil)
	{
	  BOOL loaded = [nib instantiateWithOwner: item
				  topLevelObjects: NULL];

	  if (loaded == NO)
	    {
	      NSLog(@"Could not load model %@", nib);
	    }
	}
    }
}

- (NSCollectionViewItem *) makeItemWithIdentifier: (NSUserInterfaceItemIdentifier)identifier
				     forIndexPath: (NSIndexPath *)indexPath
{
  Class cls = [[_registeredClasses objectForKey: GSNoSupplementaryElement]
		objectForKey: identifier];
  NSNib *nib = [[_registeredNibs objectForKey: GSNoSupplementaryElement]
		 objectForKey: identifier];
  NSCollectionViewItem *item = nil;

  if (cls != Nil)
    {
      item = AUTORELEASE([[cls alloc] init]);
      [self _instantiateWithItem: item];
    }
  else if (nib != nil)
    {
      NSArray *objects = nil;

      if ([nib instantiateWithOwner: nil topLevelObjects: &objects])
	{
	  NSEnumerator *en = [objects objectEnumerator];
	  id o;

	  while ((o = [en nextObject]) != nil && item == nil)
	    {
	      if ([o isKindOfClass: [NSCollectionViewItem class]])
		{
		  item = o;
		}
	    }
	}
    }
  else
    {
      [NSException raise: NSInternalInconsistencyException
		  format: @"No class or nib is registered for the item identifier %@",
	identifier];
    }

  return item;
}

- (NSView *) makeSupplementaryViewOfKind: (NSCollectionViewSupplementaryElementKind)elementKind
			  withIdentifier: (NSUserInterfaceItemIdentifier)identifier
			    forIndexPath: (NSIndexPath *)indexPath
{
  Class cls = [[_registeredClasses objectForKey: elementKind]
    objectForKey: identifier];
  NSNib *nib = [[_registeredNibs objectForKey: elementKind]
    objectForKey: identifier];
  NSView *view = nil;

  if (cls != Nil && [cls isSubclassOfClass: [NSView class]])
    {
      view = AUTORELEASE([[cls alloc] initWithFrame: NSZeroRect]);
    }
  else if (nib != nil)
    {
      NSArray *objects = nil;

      if ([nib instantiateWithOwner: nil topLevelObjects: &objects])
        {
          FOR_IN(id, object, objects)
            {
              if ([object isKindOfClass: [NSView class]])
                {
                  view = object;
                  break;
                }
            }
          END_FOR_IN(objects);
        }
    }
  if (view == nil)
    {
      [NSException raise: NSInternalInconsistencyException
                  format: @"No supplementary view for %@ with identifier %@",
                           elementKind, identifier];
    }
  [view setIdentifier: identifier];
  return view;
}

- (void) registerClass: (Class)itemClass
 forItemWithIdentifier: (NSUserInterfaceItemIdentifier)identifier
{
  [self registerClass: itemClass
	forSupplementaryViewOfKind: GSNoSupplementaryElement
	withIdentifier: identifier];
}

- (void) registerNib: (NSNib *)nib
	 forItemWithIdentifier: (NSUserInterfaceItemIdentifier)identifier
{
  [self registerNib: nib
	forSupplementaryViewOfKind: GSNoSupplementaryElement
	withIdentifier: identifier];
}

- (void) registerClass: (Class)viewClass
	 forSupplementaryViewOfKind: (NSCollectionViewSupplementaryElementKind)kind
	 withIdentifier: (NSUserInterfaceItemIdentifier)identifier
{
  NSMapTable *t = nil;

  t = [_registeredClasses objectForKey: kind];
  if (t == nil)
    {
      t = [NSMapTable strongToStrongObjectsMapTable];
      [_registeredClasses setObject: t
			     forKey: kind];
    }

  if (viewClass == Nil)
    {
      [t removeObjectForKey: identifier];
    }
  else
    {
      [[_registeredNibs objectForKey: kind] removeObjectForKey: identifier];
      [t setObject: viewClass forKey: AUTORELEASE([identifier copy])];
    }
}

- (void) registerNib: (NSNib *)nib
	 forSupplementaryViewOfKind: (NSCollectionViewSupplementaryElementKind)kind
      withIdentifier: (NSUserInterfaceItemIdentifier)identifier
{
  NSMapTable *t = nil;

  t = [_registeredNibs objectForKey: kind];
  if (t == nil)
    {
      t = [NSMapTable strongToStrongObjectsMapTable];
      [_registeredNibs setObject: t
			  forKey: kind];
    }

  if (nib == nil)
    {
      [t removeObjectForKey: identifier];
    }
  else
    {
      [[_registeredClasses objectForKey: kind] removeObjectForKey: identifier];
      [t setObject: nib forKey: AUTORELEASE([identifier copy])];
    }
}

/* Providing the collection view's data */

- (id<NSCollectionViewDataSource>) dataSource
{
  return _dataSource;
}

- (void) setDataSource: (id<NSCollectionViewDataSource>)dataSource
{
  _dataSource = dataSource;

  // Validate that required methods are implemented
  if (_dataSource != nil)
    {
      if (![_dataSource respondsToSelector: @selector(collectionView:numberOfItemsInSection:)])
	{
	  NSLog(@"NSCollectionView: DataSource %@ does not implement required method collectionView:numberOfItemsInSection:", _dataSource);
	}
      if (![_dataSource respondsToSelector: @selector(collectionView:itemForRepresentedObjectAtIndexPath:)])
	{
	  NSLog(@"NSCollectionView: DataSource %@ does not implement required method collectionView:itemForRepresentedObjectAtIndexPath:", _dataSource);
	}
    }

  [self reloadData];
}

/* Configuring the Collection view */

- (NSView *) backgroundView
{
  return _backgroundView;
}

- (void) setBackgroundView: (NSView *)backgroundView
{
  _backgroundView = backgroundView; // weak since view retains this
}

- (BOOL) backgroundViewScrollsWithContent
{
  return _backgroundViewScrollsWithContent;
}

- (void) setBackgroundViewScrollsWithContent: (BOOL)f
{
  _backgroundViewScrollsWithContent = f;
}

/* Reloading Content */
- (NSCollectionViewItem *) _itemFromDataSourceAtIndexPath: (NSIndexPath *)path
{
  NSCollectionViewItem *item = [_dataSource collectionView: self
					    itemForRepresentedObjectAtIndexPath: path];

  if (item != nil)
    {
      [self _instantiateWithItem: item];
    }
  else
    {
      NSView *view = [[NSView alloc] initWithFrame: NSZeroRect];

      item = AUTORELEASE([[NSCollectionViewItem alloc] init]);
      [item setView: view];
      RELEASE(view);
    }

  [_itemsToIndexPaths setObject: path
			 forKey: item];
  [_indexPathsToItems setObject: item
			 forKey: path];
  return item;
}

- (void) _loadItemAtIndexPath: (NSIndexPath *)path
{
  NSCollectionViewItem *item = [_indexPathsToItems objectForKey: path];

  if (item == nil)
    {
      item = [self _itemFromDataSourceAtIndexPath: path];
    }

  NSDebugLog(@"NSCollectionView _loadItemAtIndexPath:%@ item=%@ view=%@", path, item, [item view]);

  if (item != nil)
    {
      NSView *v = [item view];
      _GSCollectionViewItemTrackingView *tv = nil;
      NSArray *children;

      if (v == nil)
	{
	  NSDebugLog(@"NSCollectionView: Item %@ has no view - items must have a view to be displayed", item);
	  return;
	}

      children = [v subviews];

      FOR_IN(NSView *, child, children)
        {
          if ([child isKindOfClass: [_GSCollectionViewItemTrackingView class]])
            {
              tv = (_GSCollectionViewItemTrackingView *)child;
              break;
            }
        }
      END_FOR_IN(children);
      if (tv == nil)
        {
          tv = AUTORELEASE([[_GSCollectionViewItemTrackingView alloc]
            initWithFrame: [v bounds]]);
          [tv setAutoresizingMask: NSViewWidthSizable | NSViewHeightSizable];
          [v setNextResponder: tv];
          [tv setAlphaValue: 0.0];
          [v addSubview: tv positioned: NSWindowAbove relativeTo: nil];
        }
      [tv setItem: item];
      [tv setCollectionView: self];
      [tv setIndexPath: path];

      [_visibleItems addObject: item];
      if (_collectionViewLayout)
	{
	  NSCollectionViewLayoutAttributes *attrs =
	    [self layoutAttributesForItemAtIndexPath: path];
	  NSRect frame = [attrs frame];
	  BOOL hidden = [attrs isHidden];
	  CGFloat alpha = [attrs alpha];
	  NSSize sz = [attrs size];

	  // set attributes of item based on currently selected layout...
	  frame.size = sz;
	  [v setFrame: frame];
	  [v setHidden: hidden];
	  [v setAlphaValue: alpha];

	  [_itemsToAttributes setObject: attrs
				 forKey: item];

          if ([v superview] != self)
            {
              [self addSubview: v];
            }
	  NSDebugLog(@"NSCollectionView: Added item view %@ at frame %@", v, NSStringFromRect(frame));
	}
      else
	{
	  NSLog(@"NSCollectionViewLayout subclass is not set - item will not be displayed");
	}
    }
}

- (void) _loadSupplementaryKind: (NSString *)kind section: (NSUInteger)section
{
  NSIndexPath *path = [NSIndexPath indexPathForItem: 0 inSection: section];
  NSCollectionViewLayoutAttributes *attrs;
  NSMutableDictionary *byPath;
  NSView *view;
  BOOL isNew;

  if (![_dataSource respondsToSelector:
       @selector(collectionView:viewForSupplementaryElementOfKind:atIndexPath:)])
    {
      return;
    }
  attrs = [self layoutAttributesForSupplementaryElementOfKind: kind
                                                atIndexPath: path];
  if (attrs == nil || [attrs isHidden] || NSIsEmptyRect([attrs frame]))
    {
      return;
    }
  view = [self supplementaryViewForElementKind: kind atIndexPath: path];
  isNew = (view == nil);
  if (isNew)
    {
      view = [_dataSource collectionView: self
        viewForSupplementaryElementOfKind: kind atIndexPath: path];
    }
  if (view == nil)
    {
      return;
    }
  byPath = [_visibleSupplementaryViews objectForKey: kind];
  if (byPath == nil)
    {
      byPath = [NSMutableDictionary dictionary];
      [_visibleSupplementaryViews setObject: byPath forKey: kind];
    }
  [byPath setObject: view forKey: path];
  [view setFrame: [attrs frame]];
  [view setAlphaValue: [attrs alpha]];
  if ([view respondsToSelector: @selector(applyLayoutAttributes:)])
    {
      [(id)view applyLayoutAttributes: attrs];
    }
  if (!isNew)
    {
      return;
    }
  if ([_delegate respondsToSelector:
       @selector(collectionView:willDisplaySupplementaryView:forElementKind:atIndexPath:)])
    {
      [_delegate collectionView: self willDisplaySupplementaryView: view
                  forElementKind: kind atIndexPath: path];
    }
  [self addSubview: view];
}

/* Re-key existing section views as a group, including empty sections. */
- (void) _remapSupplementaryViews: (NSDictionary *)destinations
{
  NSMutableDictionary *kept = [NSMutableDictionary dictionary];
  NSArray *kinds = [_visibleSupplementaryViews allKeys];

  FOR_IN(NSString *, kind, kinds)
    {
      NSDictionary *byPath = [_visibleSupplementaryViews objectForKey: kind];
      NSArray *paths = [byPath allKeys];
      NSMutableDictionary *next = [NSMutableDictionary dictionary];

      FOR_IN(NSIndexPath *, path, paths)
        {
          NSView *view = [byPath objectForKey: path];
          NSNumber *section = [destinations objectForKey:
            [NSNumber numberWithInteger: [path section]]];

          if (section != nil)
            {
              NSIndexPath *newPath = [NSIndexPath indexPathForItem: 0
                inSection: [section unsignedIntegerValue]];
              NSCollectionViewLayoutAttributes *attrs;

              attrs = [self
                layoutAttributesForSupplementaryElementOfKind: kind
                                                  atIndexPath: newPath];

              if (attrs && ![attrs isHidden] && !NSIsEmptyRect([attrs frame]))
                {
                  [next setObject: view forKey: newPath];
                  continue;
                }
            }
          [view removeFromSuperview];
          if ([_delegate respondsToSelector:
            @selector(collectionView:didEndDisplayingSupplementaryView:forElementOfKind:atIndexPath:)])
            {
              [_delegate collectionView: self
                didEndDisplayingSupplementaryView: view
                       forElementOfKind: kind atIndexPath: path];
            }
        }
      END_FOR_IN(paths);
      if ([next count])
        {
          [kept setObject: next forKey: kind];
        }
    }
  END_FOR_IN(kinds);
  [_visibleSupplementaryViews setDictionary: kept];
}

- (void) _loadSectionAtIndex: (NSUInteger)cs
{
  NSInteger count = [self numberOfItemsInSection: cs];
  NSInteger item;

  [self _loadSupplementaryKind: NSCollectionElementKindSectionHeader
                       section: cs];
  for (item = 0; item < count; item++)
    {
      NSIndexPath *path = [NSIndexPath indexPathForItem: item inSection: cs];

      [self _loadItemAtIndexPath: path];
    }
  [self _loadSupplementaryKind: NSCollectionElementKindSectionFooter
                       section: cs];
}

- (void) _clearMaps
{
  [self _remapSupplementaryViews: nil];
  [_visibleItems removeAllObjects];
  [_itemsToIndexPaths removeAllObjects];
  [_indexPathsToItems removeAllObjects];
  [_itemsToAttributes removeAllObjects];

  [self setSubviews: [NSArray array]];
  [_collectionViewLayout prepareLayout];
}

- (void) _updateParentViewFrame
{
  NSEnumerator *oe = [_itemsToAttributes objectEnumerator];
  NSCollectionViewLayoutAttributes *attrs = nil;
  NSRect cf = [self frame];
  NSSize ps = cf.size;

  while ((attrs = [oe nextObject]) != nil)
    {
      NSRect f = [attrs frame];
      CGFloat w = f.origin.x + f.size.width;
      CGFloat h = f.origin.y + f.size.height;

      ps.width  = (w > ps.width) ? w : ps.width;
      ps.height = (h > ps.height) ? h : ps.height;
    }

  // Get the size proposed by the layout...
  if (_collectionViewLayout != nil && OVERRIDDEN(collectionViewContentSize))
    {
      ps = [_collectionViewLayout collectionViewContentSize];
    }
  else
    {
      NSLog(@"%@ does not override -collectionViewContentSize, some items may not be shown", NSStringFromClass([_collectionViewLayout class]));
    }

  cf.size = ps;
  _frame = cf;

  /* Keep the visible origin when possible, clamping after deletions. */
  if ([[self superview] isKindOfClass: [NSClipView class]])
    {
      NSClipView *clip = (NSClipView *)[self superview];
      [clip scrollToPoint: [clip constrainScrollPoint: [clip bounds].origin]];
    }
}

- (void) reloadData
{
  NSInteger count;
  BOOL notify;

  [GSListAnimation finishForView: self];
  if (_allowReload == NO)
    {
      return;
    }
  count = [self numberOfSections];
  if (count == 0 && [_indexPathsToItems count] == 0
      && [_visibleSupplementaryViews count] == 0)
    {
      return;
    }

  /* A provider may raise while loading a section. Permit subsequent
     reloads and restore the caller's notification setting in either case. */
  notify = [self postsFrameChangedNotifications];
  _allowReload = NO;
  NS_DURING
    if (count > 0)
      {
        NSView *parent = [self superview];
        NSRect frame = parent ? [parent bounds] : [self frame];

        [self setPostsFrameChangedNotifications: NO];
        frame.size.height = MAX(count * _itemSize.height, frame.size.height);
        [self setFrame: frame];
      }
    [self _clearMaps];
    if (count > 0)
      {
        NSInteger section;

        for (section = 0; section < count; section++)
          {
            [self _loadSectionAtIndex: section];
          }
        [self _updateParentViewFrame];
      }
  NS_HANDLER
    [self setPostsFrameChangedNotifications: notify];
    _allowReload = YES;
    [localException raise];
  NS_ENDHANDLER
  [self setPostsFrameChangedNotifications: notify];
  _allowReload = YES;
}

/* oldPaths maps final positions to their pre-update positions. Rebuild
   both maps before requesting new items so swaps cannot overwrite a peer. */
- (void) _gsUpdateItems: (NSDictionary *)oldPaths
              sections: (NSDictionary *)destinations
             animation: (GSListAnimation *)animation
{
  if (!_allowReload)
    {
      return;
    }
  _allowReload = NO;
  NS_DURING
    [self _gsRemapItems: oldPaths sections: destinations animation: animation];
  NS_HANDLER
    _allowReload = YES;
    [localException raise];
  NS_ENDHANDLER
  _allowReload = YES;
}

- (void) _gsRemapItems: (NSDictionary *)oldPaths
              sections: (NSDictionary *)destinations
             animation: (GSListAnimation *)animation
{
  NSMapTable *previous = _indexPathsToItems;
  NSArray *paths = [oldPaths allKeys];
  NSArray *oldItems = [[previous objectEnumerator] allObjects];
  NSInteger section;
  NSInteger count = [self numberOfSections];

  _indexPathsToItems = RETAIN([NSMapTable strongToStrongObjectsMapTable]);
  [_visibleItems removeAllObjects];
  [_itemsToAttributes removeAllObjects];
  [_itemsToIndexPaths removeAllObjects];
  FOR_IN(NSIndexPath *, path, paths)
    {
      id item = [previous objectForKey: [oldPaths objectForKey: path]];

      if (item != nil)
        {
          [_indexPathsToItems setObject: item forKey: path];
          [_itemsToIndexPaths setObject: path forKey: item];
        }
    }
  END_FOR_IN(paths);
  FOR_IN(NSCollectionViewItem *, item, oldItems)
    {
      NSView *view = [item view];

      if ([_itemsToIndexPaths objectForKey: item] != nil)
        {
          [animation recordView: view];
        }
      else
        {
          [animation removeView: view];
        }
    }
  END_FOR_IN(oldItems);
  RELEASE(previous);
  [_collectionViewLayout prepareLayout];
  [self _remapSupplementaryViews: destinations];
  for (section = 0; section < count; section++)
    {
      [self _loadSectionAtIndex: section];
    }
  [self _updateParentViewFrame];
  FOR_IN(NSCollectionViewItem *, item, _visibleItems)
    {
      [animation updateView: [item view]];
    }
  END_FOR_IN(_visibleItems);
}

- (GSCollectionBatch *) _currentBatch
{
  GSCollectionBatch *batch = [collectionBatches objectForKey: self];

  return batch ? batch : AUTORELEASE([[GSCollectionBatch alloc] init]);
}

/* Build a simultaneous mapping before touching the live views. An item
   may move across sections even when both sections also change indexes. */
- (void) _commitBatch: (GSCollectionBatch *)batch
{
  NSMutableDictionary *keep = [NSMutableDictionary dictionary];
  NSMutableDictionary *destinations = [NSMutableDictionary dictionary];
  NSMutableSet *selection = [NSMutableSet set];
  NSMutableDictionary *remaining = [NSMutableDictionary dictionary];
  NSArray *oldPaths;
  NSMutableSet *sources;
  NSSet *targets;
  NSInteger count;
  NSInteger oldCount;
  NSUInteger nextSection = 0;
  NSUInteger section;
  GSListAnimation *animation;

  if ([collectionBatches objectForKey: self] != nil)
    {
      return;
    }
  [GSListAnimation finishForView: self];
  count = [self numberOfSections];
  oldCount = count + (NSInteger)[batch->removedSections count]
    - (NSInteger)[batch->insertedSections count];
  if (count < 0 || oldCount < 0
      || ([batch->reloadSections count] > 0
          && [batch->reloadSections lastIndex] >= (NSUInteger)oldCount)
      || ([batch->removedSections count] > 0
          && [batch->removedSections lastIndex] >= (NSUInteger)oldCount)
      || ([batch->insertedSections count] > 0
          && [batch->insertedSections lastIndex] >= (NSUInteger)count))
    {
      [NSException raise: NSInternalInconsistencyException
                  format: @"Invalid section indexes in collection update"];
    }

  sources = [NSMutableSet setWithSet: batch->removed];
  [sources unionSet: batch->reloads];
  FOR_IN(NSIndexPath *, source, sources)
    {
      if ([source length] != 2
          || [_indexPathsToItems objectForKey: source] == nil)
        {
          [NSException raise: NSInternalInconsistencyException
                      format: @"Invalid collection update source %@", source];
        }
    }
  END_FOR_IN(sources);
  targets = batch->inserted;
  FOR_IN(NSIndexPath *, target, targets)
    {
      if ([target length] != 2 || [target section] < 0
          || [target section] >= count || [target item] < 0
          || [target item] >= [self numberOfItemsInSection: [target section]])
        {
          [NSException raise: NSInternalInconsistencyException
                      format: @"Invalid item destination %@", target];
        }
    }
  END_FOR_IN(targets);

  oldPaths = [[[_indexPathsToItems keyEnumerator] allObjects]
    sortedArrayUsingSelector: @selector(compare:)];
  FOR_IN(NSIndexPath *, path, oldPaths)
    {
      NSNumber *key = [NSNumber numberWithInteger: [path section]];
      NSMutableArray *items = [remaining objectForKey: key];

      if (![batch->removed containsObject: path])
        {
          if (items == nil)
            {
              items = [NSMutableArray array];
              [remaining setObject: items forKey: key];
            }
          [items addObject: path];
        }
    }
  END_FOR_IN(oldPaths);

  for (section = 0; section < (NSUInteger)count; section++)
    {
      NSNumber *key = [NSNumber numberWithUnsignedInteger: section];
      NSNumber *previous = [batch->sectionMoves objectForKey: key];
      NSInteger itemCount = [self numberOfItemsInSection: section];
      NSArray *survivors;
      NSUInteger nextItem = 0;
      NSInteger item;

      if (![batch->insertedSections containsIndex: section])
        {
          while ([batch->removedSections containsIndex: nextSection])
            {
              nextSection++;
            }
          previous = [NSNumber numberWithUnsignedInteger: nextSection++];
        }
      if (previous != nil
          && ![batch->reloadSections containsIndex:
            [previous unsignedIntegerValue]])
        {
          [destinations setObject: key forKey: previous];
        }
      survivors = previous ? [remaining objectForKey: previous] : nil;
      for (item = 0; item < itemCount; item++)
        {
          NSIndexPath *path =
            [NSIndexPath indexPathForItem: item inSection: section];
          NSIndexPath *old = [batch->moves objectForKey: path];

          if (previous != nil && ![batch->inserted containsObject: path])
            {
              if (nextItem >= [survivors count])
                {
                  [NSException raise: NSInternalInconsistencyException
                              format: @"Missing insertion in section %lu",
                                (unsigned long)section];
                }
              old = [survivors objectAtIndex: nextItem++];
            }
          if (old == nil)
            {
              continue;
            }
          if ([_selectionIndexPaths containsObject: old])
            {
              [selection addObject: path];
            }
          if (![batch->reloads containsObject: old]
              && ![batch->reloadSections containsIndex: [old section]])
            {
              [keep setObject: old forKey: path];
            }
        }
      if (nextItem != [survivors count])
        {
          [NSException raise: NSInternalInconsistencyException
                      format: @"Missing deletion in section %lu",
                        (unsigned long)section];
        }
    }
  animation = AUTORELEASE([[GSListAnimation alloc] initWithView: self
    options: NSTableViewAnimationEffectFade]);
  [self _gsUpdateItems: keep sections: destinations animation: animation];
  [self setSelectionIndexPaths: selection];
  FOR_IN(NSIndexPath *, selected, selection)
    {
      [[self itemAtIndexPath: selected] setSelected: YES];
    }
  END_FOR_IN(selection);
  [animation startWithDelegate: batch];
}

- (void) reloadSections: (NSIndexSet *)sections
{
  GSCollectionBatch *batch = [self _currentBatch];

  [batch->reloadSections addIndexes: sections];
  [self _commitBatch: batch];
}

- (void) reloadItemsAtIndexPaths: (NSSet *)indexPaths
{
  GSCollectionBatch *batch = [self _currentBatch];

  [batch->reloads unionSet: indexPaths];
  [self _commitBatch: batch];
}

/* Prefetching Collection View Cells and Data */

- (id<NSCollectionViewPrefetching>) prefetchDataSource
{
  return _prefetchDataSource;
}

- (void) setPrefetchDataSource: (id<NSCollectionViewPrefetching>)prefetchDataSource
{
  _prefetchDataSource = prefetchDataSource;
}

/* Getting the State of the Collection View */

- (NSInteger) numberOfSections
{
  NSInteger n = 1;  // Default to 1 section if not implemented

  if (_dataSource != nil && [_dataSource respondsToSelector: @selector(numberOfSectionsInCollectionView:)])
    {
      n = [_dataSource numberOfSectionsInCollectionView: self];
    }
  else if (_dataSource == nil)
    {
      n = 0;  // No sections if no data source
    }

  return n;
}

- (NSInteger) numberOfItemsInSection: (NSInteger)section
{
  // Since this is a required method by the delegate we can assume it's presence
  // if it is not there, tests on macOS indicate that an unrecognized selector
  // exception is thrown.
  if (_dataSource == nil)
    {
      return 0;
    }
  return [_dataSource collectionView: self numberOfItemsInSection: section];
}

/* Inserting, Moving and Deleting Items */

- (void) insertItemsAtIndexPaths: (NSSet *)indexPaths
{
  GSCollectionBatch *batch = [self _currentBatch];

  [batch->inserted unionSet: indexPaths];
  [self _commitBatch: batch];
}

- (void) moveItemAtIndexPath: (NSIndexPath *)indexPath
		 toIndexPath: (NSIndexPath *)newIndexPath
{
  GSCollectionBatch *batch = [self _currentBatch];

  if ([batch->removed containsObject: indexPath]
      || [batch->inserted containsObject: newIndexPath])
    {
      [NSException raise: NSInternalInconsistencyException
                  format: @"Conflicting moves in collection update"];
    }
  [batch->removed addObject: indexPath];
  [batch->inserted addObject: newIndexPath];
  [batch->moves setObject: indexPath forKey: newIndexPath];
  [self _commitBatch: batch];
}

- (void) deleteItemsAtIndexPaths: (NSSet *)indexPaths
{
  GSCollectionBatch *batch = [self _currentBatch];

  [batch->removed unionSet: indexPaths];
  [self _commitBatch: batch];
}

/* Inserting, Moving, Deleting and Collapsing Sections */

- (void) insertSections: (NSIndexSet *)sections
{
  GSCollectionBatch *batch = [self _currentBatch];

  [batch->insertedSections addIndexes: sections];
  [self _commitBatch: batch];
}

- (void) moveSection: (NSInteger)section
	   toSection: (NSInteger)newSection
{
  GSCollectionBatch *batch = [self _currentBatch];

  if ([batch->removedSections containsIndex: section]
      || [batch->insertedSections containsIndex: newSection])
    {
      [NSException raise: NSInternalInconsistencyException
                  format: @"Conflicting moves in collection update"];
    }
  [batch->removedSections addIndex: section];
  [batch->insertedSections addIndex: newSection];
  [batch->sectionMoves setObject: [NSNumber numberWithInteger: section]
                         forKey: [NSNumber numberWithInteger: newSection]];
  [self _commitBatch: batch];
}

- (void) deleteSections: (NSIndexSet *)sections
{
  GSCollectionBatch *batch = [self _currentBatch];

  [batch->removedSections addIndexes: sections];
  [self _commitBatch: batch];
}

// 10.12 method...

- (IBAction) toggleSectionCollapse: (id)sender
{
}

// 10.11 methods...

- (BOOL) allowsEmptySelection
{
  return _allowsEmptySelection;
}

- (void) setAllowsEmptySelection: (BOOL)flag
{
  _allowsEmptySelection = flag;
}

- (IBAction) selectAll: (id)sender
{
  NSMutableSet *paths = [NSMutableSet setWithCapacity: [_itemsToIndexPaths count]];

  FOR_IN(NSCollectionViewItem*, obj, _itemsToIndexPaths)
    {
      NSIndexPath *p = [_itemsToIndexPaths objectForKey: obj];

      [paths addObject: p];
    }
  END_FOR_IN(_itemsToIndexPaths);

  [self setSelectionIndexPaths: paths];
}

- (IBAction) deselectAll: (id)sender
{
  NSMutableSet *paths = [NSMutableSet setWithCapacity: [_itemsToIndexPaths count]];

  FOR_IN(NSCollectionViewItem*, obj, _itemsToIndexPaths)
    {
      NSIndexPath *p = [_itemsToIndexPaths objectForKey: obj];

      [paths addObject: p];
    }
  END_FOR_IN(_itemsToIndexPaths);

  [self deselectItemsAtIndexPaths: paths];
}

- (void) selectItemsAtIndexPaths: (NSSet *)indexPaths
		  scrollPosition: (NSCollectionViewScrollPosition)scrollPosition
{
  NSMutableSet *paths = [NSMutableSet setWithCapacity: [_itemsToIndexPaths count]];

  FOR_IN (NSIndexPath*, p, indexPaths)
    {
      [paths addObject: p];
    }
  END_FOR_IN(indexPaths);

  [self setSelectionIndexPaths: paths];
}

- (void) deselectItemsAtIndexPaths: (NSSet *)indexPaths
{
  NSMutableSet *newSelection = [NSMutableSet setWithSet: _selectionIndexPaths];

  FOR_IN (NSIndexPath*, p, indexPaths)
    {
      [newSelection removeObject: p];
    }
  END_FOR_IN(indexPaths);

  [self setSelectionIndexPaths: newSelection];
}

/* Getting Layout Information */

- (NSCollectionViewLayoutAttributes *) layoutAttributesForItemAtIndexPath: (NSIndexPath *)indexPath
{
  NSCollectionViewLayoutAttributes *attrs =
    [_collectionViewLayout layoutAttributesForItemAtIndexPath: indexPath];
  return attrs;
}

- (NSCollectionViewLayoutAttributes *) layoutAttributesForSupplementaryElementOfKind: (NSCollectionViewSupplementaryElementKind)kind
									 atIndexPath: (NSIndexPath *)indexPath
{
  NSCollectionViewLayoutAttributes *attrs =
    [_collectionViewLayout layoutAttributesForSupplementaryViewOfKind: kind
							  atIndexPath: indexPath];
  return attrs;
}

/* Animating Multiple Changes */

- (void) performBatchUpdates: (GSCollectionViewPerformBatchUpdatesBlock) updates
	   completionHandler: (GSCollectionViewCompletionHandlerBlock) completionHandler
{
  GSCollectionBatch *batch = AUTORELEASE([[GSCollectionBatch alloc] init]);

  if (collectionBatches == nil)
    {
      collectionBatches = RETAIN([NSMapTable weakToStrongObjectsMapTable]);
    }
  if ([collectionBatches objectForKey: self] != nil)
    {
      [NSException raise: NSInternalInconsistencyException
                  format: @"Nested collection updates are not supported"];
    }
  if (completionHandler != NULL)
    {
      batch->completion = Block_copy(completionHandler);
    }
  [collectionBatches setObject: batch forKey: self];
  NS_DURING
    CALL_BLOCK_NO_ARGS(updates);
  NS_HANDLER
    [collectionBatches removeObjectForKey: self];
    [localException raise];
  NS_ENDHANDLER
  [collectionBatches removeObjectForKey: self];
  [self _commitBatch: batch];
}

@end
