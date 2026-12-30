#import "Testing.h"
#import <Foundation/NSProcessInfo.h>
#import <AppKit/NSView.h>
#import <AppKit/NSViewController.h>

@interface NSViewController (AssociationTest)
+ (NSViewController *) _viewControllerForView: (NSView *)aView;
@end

static BOOL viewDestroyed, mappedDuringDealloc;

@interface OwnedView : NSView
@end
@implementation OwnedView
- (void) dealloc
{
  mappedDuringDealloc = [NSViewController _viewControllerForView: self] != nil;
  viewDestroyed = YES;
  [super dealloc];
}
@end

int
main(int argc, char **argv, char **envp)
{
  GSInitializeProcess(argc, argv, envp);
  START_SET("NSViewController non-owning association")

  NSView *first = [[NSView alloc] initWithFrame: NSZeroRect];
  NSView *second = [[NSView alloc] initWithFrame: NSZeroRect];
  NSViewController *controller = [[NSViewController alloc] init];
  NSViewController *replacement = [[NSViewController alloc] init];

  PASS([NSViewController _viewControllerForView: first] == nil,
    "a view initially has no controller");
  [controller setView: first];
  PASS([NSViewController _viewControllerForView: first] == controller,
    "setting a view registers its controller");
  [controller setView: second];
  PASS([NSViewController _viewControllerForView: first] == nil
    && [NSViewController _viewControllerForView: second] == controller,
    "replacing a view removes its old association");

  [replacement setView: second];
  [controller setView: nil];
  PASS([NSViewController _viewControllerForView: second] == replacement,
    "clearing an old controller preserves the current association");
  RELEASE(replacement);
  PASS([NSViewController _viewControllerForView: second] == nil,
    "releasing a controller clears its association without retaining it");

  {
    OwnedView *owned = [[OwnedView alloc] initWithFrame: NSZeroRect];
    [controller setView: owned];
    RELEASE(owned);
    PASS(!viewDestroyed, "the controller keeps its associated view alive");
    PASS([NSViewController _viewControllerForView: [controller view]] == controller,
         "the association remains valid while the controller owns the view");
    [controller setView: nil];
    PASS(viewDestroyed && !mappedDuringDealloc,
         "the association is removed before the owned view is destroyed");
  }

  RELEASE(controller);
  RELEASE(first);
  RELEASE(second);

  END_SET("NSViewController non-owning association")
  return 0;
}
