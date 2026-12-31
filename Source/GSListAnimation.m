/* View-based list transitions.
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
#import <Foundation/NSDate.h>
#import <Foundation/NSMapTable.h>
#import <Foundation/NSRunLoop.h>
#import <Foundation/NSTimer.h>
#import <Foundation/NSValue.h>
#import "AppKit/NSApplication.h"
#import "AppKit/NSEvent.h"
#import "AppKit/NSBitmapImageRep.h"
#import "AppKit/NSImage.h"
#import "AppKit/NSWindow.h"
#import "GSListAnimation.h"
#import "GSFastEnumeration.h"

/* Use a temporary image for fades. NSView alpha alone does not composite
   the contents of its descendants on non-layer-backed backends. */
@interface GSListTransition : NSView
{
  NSImage *_image;
  NSView *_original;
  NSRect _from;
  NSRect _to;
  CGFloat _opacity;
  BOOL _removing;
  BOOL _fade;
}

- (id) initWithView: (NSView *)view from: (NSRect)from to: (NSRect)to
           removing: (BOOL)removing fade: (BOOL)fade;
- (void) advance: (CGFloat)progress;
- (void) finish;

@end

@implementation GSListTransition

- (id) initWithView: (NSView *)view from: (NSRect)from to: (NSRect)to
           removing: (BOOL)removing fade: (BOOL)fade
{
  self = [super initWithFrame: from];
  if (self != nil)
    {
      NSBitmapImageRep *rep;

      [view displayIfNeeded];
      rep = [view bitmapImageRepForCachingDisplayInRect: [view bounds]];
      if (rep == nil)
        {
          RELEASE(self);
          return nil;
        }
      _image = [[NSImage alloc] initWithSize: [view bounds].size];
      [_image addRepresentation: rep];
      _from = from;
      _to = to;
      _removing = removing;
      _fade = fade;
      if (!removing)
        {
          _original = RETAIN(view);
          [view setHidden: YES];
        }
      [self advance: 0];
    }
  return self;
}

- (void) dealloc
{
  RELEASE(_image);
  RELEASE(_original);
  DEALLOC;
}

- (NSView *) hitTest: (NSPoint)point
{
  return nil;
}

- (void) drawRect: (NSRect)dirty
{
  [_image drawInRect: [self bounds] fromRect: NSZeroRect
           operation: NSCompositeSourceOver fraction: _opacity];
}

- (void) advance: (CGFloat)p
{
  NSRect rect = _from;

  rect.origin.x += p * (_to.origin.x - _from.origin.x);
  rect.origin.y += p * (_to.origin.y - _from.origin.y);
  rect.size.width += p * (_to.size.width - _from.size.width);
  rect.size.height += p * (_to.size.height - _from.size.height);
  _opacity = _fade ? (_removing ? 1 - p : p) : 1;
  [self setFrame: rect];
  [self setNeedsDisplay: YES];
}

- (void) finish
{
  [_original setHidden: NO];
  [_original setNeedsDisplay: YES];
  [self removeFromSuperview];
}

@end

/* Only running animations are registered. A new update first commits the
   previous presentation so old timers cannot overwrite newer changes. */
static NSMapTable *runningAnimations;

@implementation GSListAnimation

- (id) initWithView: (NSView *)view
  options: (NSTableViewAnimationOptions)options
{
  self = [super init];
  if (self != nil)
    {
      _owner = RETAIN(view);
      _options = options;
      _frames = RETAIN([NSMapTable strongToStrongObjectsMapTable]);
      _changes = [[NSMutableArray alloc] init];
    }
  return self;
}

- (void) dealloc
{
  RELEASE(_delegate);
  RELEASE(_owner);
  RELEASE(_frames);
  RELEASE(_changes);
  DEALLOC;
}

- (void) recordView: (NSView *)view
{
  if (_options != 0 && view != nil)
    {
      [_frames setObject: [NSValue valueWithRect: [view frame]] forKey: view];
    }
}

- (void) _transition: (NSView *)view removing: (BOOL)removing
{
  NSRect rect = [view frame];
  NSValue *previous = [_frames objectForKey: view];
  BOOL entering = previous == nil;
  NSRect other = entering ? rect : [previous rectValue];
  GSListTransition *change;

  if (!_options || ![[_owner window] isVisible] || [view isHidden]
      || [view superview] != _owner || NSIsEmptyRect(rect)
      || !NSIntersectsRect(rect, [_owner visibleRect]))
    {
      return;
    }
  if (entering || removing)
    {
      other = rect;
      switch (_options & 0xf0)
        {
          case NSTableViewAnimationSlideLeft:
            other.origin.x -= rect.size.width;
            break;
          case NSTableViewAnimationSlideRight:
            other.origin.x += rect.size.width;
            break;
          case NSTableViewAnimationSlideUp:
            other.origin.y -= rect.size.height;
            break;
          case NSTableViewAnimationSlideDown:
            other.origin.y += rect.size.height;
            break;
        }
      if (_options & NSTableViewAnimationEffectGap)
        {
          other.size.height = 1;
        }
    }
  else if (NSEqualRects(rect, other))
    {
      return;
    }
  change = [[GSListTransition alloc] initWithView: view
    from: removing ? rect : other to: removing ? other : rect
    removing: removing fade: (entering || removing)
      && (_options & NSTableViewAnimationEffectFade)];
  if (change != nil)
    {
      [_changes addObject: change];
      RELEASE(change);
    }
}

- (void) removeView: (NSView *)view
{
  [self _transition: view removing: YES];
  [view removeFromSuperview];
}

- (void) updateView: (NSView *)view
{
  [self _transition: view removing: NO];
}

- (void) _finish: (BOOL)completed
{
  RETAIN(self);
  [_timer invalidate];
  _timer = nil;
  if ([runningAnimations objectForKey: _owner] == self)
    {
      [runningAnimations removeObjectForKey: _owner];
    }
  FOR_IN(GSListTransition *, change, _changes)
    {
      [change finish];
    }
  END_FOR_IN(_changes);
  if (!completed
      && [_delegate respondsToSelector: @selector(_gsListAnimationDidStop)])
    {
      [_delegate _gsListAnimationDidStop];
    }
  else
    {
      [_delegate _gsListAnimationDidFinish];
    }
  DESTROY(_delegate);
  RELEASE(self);
}

+ (void) finishForView: (NSView *)view
{
  [[runningAnimations objectForKey: view] _finish: NO];
}

- (void) _tick: (NSTimer *)timer
{
  CGFloat p = ([NSDate timeIntervalSinceReferenceDate] - _start) / 0.25;

  if (p >= 1)
    {
      [self _finish: YES];
      return;
    }
  FOR_IN(GSListTransition *, change, _changes)
    {
      [change advance: p * p * (3 - 2 * p)];
    }
  END_FOR_IN(_changes);
}

- (void) startWithDelegate: (id<GSListAnimationDelegate>)delegate
{
  DESTROY(_frames);
  if ([_changes count] == 0)
    {
      [delegate _gsListAnimationDidFinish];
      return;
    }
  /* The animation owns its one-shot callback until the timer finishes. */
  _delegate = RETAIN(delegate);
  if (runningAnimations == nil)
    {
      runningAnimations = RETAIN([NSMapTable strongToStrongObjectsMapTable]);
    }
  [GSListAnimation finishForView: _owner];
  [runningAnimations setObject: self forKey: _owner];
  FOR_IN(GSListTransition *, change, _changes)
    {
      [_owner addSubview: change];
    }
  END_FOR_IN(_changes);
  _start = [NSDate timeIntervalSinceReferenceDate];
  _timer = [NSTimer scheduledTimerWithTimeInterval: 1.0 / 60
    target: self selector: @selector(_tick:) userInfo: nil repeats: YES];
  [[NSRunLoop currentRunLoop] addTimer: _timer
    forMode: NSModalPanelRunLoopMode];
  [[NSRunLoop currentRunLoop] addTimer: _timer
    forMode: NSEventTrackingRunLoopMode];
}

@end
