#import "Testing.h"

#import <Foundation/NSAutoreleasePool.h>
#import <Foundation/NSException.h>
#import <Foundation/NSURL.h>
#import <AppKit/NSApplication.h>
#import <AppKit/NSPanel.h>
#import <AppKit/NSWorkspace.h>
#import <objc/runtime.h>

static BOOL fallbackResult = NO;
static int fallbacks = 0;
static int alerts = 0;
static int alertsBeforeFallback = 0;

static BOOL
openUnknown(id self, SEL _cmd, NSString *path)
{
  fallbacks++;
  alertsBeforeFallback = alerts;
  return fallbackResult;
}

static BOOL
performService(id self, SEL _cmd, NSString *item, NSPasteboard *pb, BOOL flag)
{
  return NO;
}

static NSInteger
runModalForWindow(id self, SEL _cmd, NSWindow *window)
{
  alerts++;
  return NSAlertDefaultReturn;
}

static void
replace(Class c, NSString *name, IMP imp)
{
  SEL		sel = NSSelectorFromString(name);
  Method	method = class_getInstanceMethod(c, sel);

  class_replaceMethod(c, sel, imp, method_getTypeEncoding(method));
}

int main()
{
  NSAutoreleasePool	*arp = [NSAutoreleasePool new];

  START_SET("NSWorkspace openURL: with no application or service")

    NSWorkspace	*workspace;
    NSURL	*url;
    BOOL	result;

    NS_DURING
      {
	[NSApplication sharedApplication];
      }
    NS_HANDLER
      {
	if ([[localException name]
	  isEqualToString: NSInternalInconsistencyException])
	  {
	    SKIP("It looks like GNUstep backend is not yet installed")
	  }
      }
    NS_ENDHANDLER

    workspace = [NSWorkspace sharedWorkspace];
    url = [NSURL URLWithString: @"x-gnustep-unhandled:test"];

    replace([NSWorkspace class], @"_openUnknown:", (IMP)openUnknown);
    replace(NSClassFromString(@"GSServicesManager"),
      @"performService:withPasteboard:alertOnError:", (IMP)performService);
    replace([NSApplication class],
      @"runModalForWindow:", (IMP)runModalForWindow);

    fallbackResult = YES;
    result = [workspace openURL: url];
    PASS(fallbacks == 1, "the last handler is tried")
    PASS(result == YES, "a successful last handler makes openURL: return YES")
    PASS(alerts == 0, "no alert is shown when the last handler succeeds")

    fallbackResult = NO;
    fallbacks = 0;
    alerts = 0;
    result = [workspace openURL: url];
    PASS(fallbacks == 1, "the last handler is tried before failing")
    PASS(result == NO, "a failing last handler makes openURL: return NO")
    PASS(alerts == 1, "one alert is shown when the last handler fails")
    PASS(alertsBeforeFallback == 0, "the alert follows the last handler")

  END_SET("NSWorkspace openURL: with no application or service")

  [arp drain];
  return 0;
}
