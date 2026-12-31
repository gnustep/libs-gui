/* Private transitions shared by table and collection views.

   Author: Gregory Casamento <greg.casamento@gmail.com>

   This file is part of the GNUstep GUI Library and is distributed under
   the GNU Lesser General Public License, version 2 or later.
*/

#import "AppKit/NSDiffableDataSource.h"

@class NSTimer, NSMapTable;

@protocol GSListAnimationDelegate <NSObject>

- (void) _gsListAnimationDidFinish;
#if GS_PROTOCOLS_HAVE_OPTIONAL
@optional
#endif

- (void) _gsListAnimationDidStop;

@end

/* Record the original frames before changing the model. The views in the
   second pass are matched by identity, independently of their new indexes. */
@interface GSListAnimation : NSObject
{
  NSView *_owner;
  NSMapTable *_frames;
  NSMutableArray *_changes;
  NSTimer *_timer;
  NSTimeInterval _start;
  id<GSListAnimationDelegate> _delegate;
  NSTableViewAnimationOptions _options;
}

+ (void) finishForView: (NSView *)view;
- (id) initWithView: (NSView *)view
  options: (NSTableViewAnimationOptions)options;
- (void) recordView: (NSView *)view;
- (void) removeView: (NSView *)view;
- (void) updateView: (NSView *)view;
- (void) startWithDelegate: (id<GSListAnimationDelegate>)delegate;

@end

@interface NSCollectionView (GSListUpdates)

- (void) _gsUpdateItems: (NSDictionary *)oldPaths
              sections: (NSDictionary *)destinations
             animation: (GSListAnimation *)animation;

@end

@interface NSTableView (GSListUpdates)

- (void) _gsUpdateRows: (NSDictionary *)destinations
             animation: (GSListAnimation *)animation;

@end

@interface NSCollectionViewDiffableDataSource (GSListUpdates)
  <GSListAnimationDelegate>

@end

@interface NSTableViewDiffableDataSource (GSListUpdates)
  <GSListAnimationDelegate>

- (NSView *) tableView: (NSTableView *)tableView
 viewForSectionHeaderInSection: (NSInteger)section;
- (BOOL) _gsIsHeaderRow: (NSInteger)row;

@end
