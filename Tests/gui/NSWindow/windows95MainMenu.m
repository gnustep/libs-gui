/* Under NSWindows95InterfaceStyle the main menu is drawn in each main window.
   Windows that are ordered in after setMainMenu: must pick up the main menu
   automatically, using the same canBecomeMainWindow filter as
   -[GSTheme updateAllWindowsWithMenu:]. */
#include "Testing.h"

#include <Foundation/NSAutoreleasePool.h>
#include <Foundation/NSNotification.h>
#include <Foundation/NSUserDefaults.h>

#include <AppKit/NSApplication.h>
#include <AppKit/NSInterfaceStyle.h>
#include <AppKit/NSMenu.h>
#include <AppKit/NSMenuItem.h>
#include <AppKit/NSPanel.h>
#include <AppKit/NSWindow.h>

int
main(int argc, const char **argv)
{
  NSUserDefaults *defs;
  NSMenu *mainMenu;
  NSWindow *early;
  NSWindow *late;
  NSPanel *panel;

  START_SET("NSWindow Windows95 main menu")

  defs = [NSUserDefaults standardUserDefaults];
  [defs setObject: @"NSWindows95InterfaceStyle" forKey: @"NSMenuInterfaceStyle"];

  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  NS_DURING
    {
      mainMenu = AUTORELEASE([[NSMenu alloc] initWithTitle: @"Main"]);
      [mainMenu addItemWithTitle: @"File"
                          action: NULL
                   keyEquivalent: @""];
      [NSApp setMainMenu: mainMenu];

      /* Same ordering as NSMenu -applicationDidFinishLaunching:, after the
         first main window exists. */
      early = AUTORELEASE([[NSWindow alloc]
        initWithContentRect: NSMakeRect(0, 0, 200, 150)
                  styleMask: NSTitledWindowMask | NSClosableWindowMask
                    backing: NSBackingStoreBuffered
                      defer: NO]);
      [early makeKeyAndOrderFront: nil];
      [[NSNotificationCenter defaultCenter]
        postNotificationName: NSApplicationDidFinishLaunchingNotification
                        object: NSApp];
      PASS([early menu] == mainMenu,
           "a window present for applicationDidFinishLaunching: gets the menu");

      late = AUTORELEASE([[NSWindow alloc]
        initWithContentRect: NSMakeRect(50, 50, 200, 150)
                  styleMask: NSTitledWindowMask | NSClosableWindowMask
                    backing: NSBackingStoreBuffered
                      defer: NO]);
      [late makeKeyAndOrderFront: nil];
      PASS([late menu] == mainMenu,
           "a window created after launch gets the main menu");

      panel = AUTORELEASE([[NSPanel alloc]
        initWithContentRect: NSMakeRect(0, 0, 180, 120)
                  styleMask: NSTitledWindowMask | NSClosableWindowMask
                    backing: NSBackingStoreBuffered
                      defer: NO]);
      [panel makeKeyAndOrderFront: nil];
      PASS([panel menu] == nil,
           "a panel does not get the in-window main menu");
    }
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException]
        || [[localException name] isEqualToString: @"NSWindowServerCommunicationException"])
      SKIP("It looks like GNUstep backend is not yet installed")
    else
      [localException raise];
  NS_ENDHANDLER

  END_SET("NSWindow Windows95 main menu")

  return 0;
}