/* 
   NSPrintOperation.m

   Controls operations generating print jobs.

   Copyright (C) 1996,2004 Free Software Foundation, Inc.

   Author:  Scott Christley <scottc@net-community.com>
   Date: 1996
   Author: Fred Kiefer <FredKiefer@gmx.de>
   Date: November 2000
   Started implementation.
   Modified for Printing Backend Support
   Author: Chad Hardin <cehardin@mac.com>
   Date: June 2004

   This file is part of the GNUstep GUI Library.

   This library is free software; you can redistribute it and/or
   modify it under the terms of the GNU Lesser General Public
   License as published by the Free Software Foundation; either
   version 2 of the License, or (at your option) any later version.

   This library is distributed in the hope that it will be useful,
   but WITHOUT ANY WARRANTY; without even the implied warranty of
   MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.	 See the GNU
   Lesser General Public License for more details.

   You should have received a copy of the GNU Lesser General Public
   License along with this library; see the file COPYING.LIB.
   If not, see <http://www.gnu.org/licenses/> or write to the 
   Free Software Foundation, 51 Franklin Street, Fifth Floor, 
   Boston, MA 02110-1301, USA.
*/ 

#include <limits.h>
#include <float.h>
#include <math.h>
#include "config.h"
#import <Foundation/NSArray.h>
#import <Foundation/NSString.h>
#import <Foundation/NSDebug.h>
#import <Foundation/NSData.h>
#import <Foundation/NSFileManager.h>
#import <Foundation/NSException.h>
#import <Foundation/NSPathUtilities.h>
#import <Foundation/NSProcessInfo.h>
#import <Foundation/NSTask.h>
#import <Foundation/NSThread.h>
#import <Foundation/NSUserDefaults.h>
#import <Foundation/NSValue.h>
#import "AppKit/AppKitExceptions.h"
#import "AppKit/NSAffineTransform.h"
#import "AppKit/NSApplication.h"
#import "AppKit/NSGraphicsContext.h"
#import "AppKit/NSView.h"
#import "AppKit/NSPrinter.h"
#import "AppKit/NSPrintPanel.h"
#import "AppKit/NSPrintInfo.h"
#import "AppKit/NSPrintOperation.h"
#import "AppKit/NSWorkspace.h"
#import "AppKit/PSOperators.h"
#import "GNUstepGUI/GSEPSPrintOperation.h"
#import "GNUstepGUI/GSPDFPrintOperation.h"
#import "GNUstepGUI/GSPrintOperation.h"
#import "GSGuiPrivate.h"

#define NSNUMBER(a) [NSNumber numberWithInt: (a)]
#define NSFNUMBER(a) [NSNumber numberWithDouble: (a)]

/*
 * When a view gets printed it may need to be split up into segments, if the 
 * views printed rectangle (after scaling) is bigger than the used area on the page.
 * Page boundaries are adjusted by the view and cached before output begins.
 * An independent concept is that multuple pages may be put on one sheet of paper.
 * This is taken care of by nup, nupScale and the grid of nupColumns by
 * nupRows, chosen to show the pages largest, with the sheet turned against
 * the pages where that fits them better. Only even values (or 1, when we
 * don't use multiple pages) are allowed. Each page is placed in its cell
 * of the sheet by -_displayPageInRect:withInfo:knowsPageRange:.
 */
/* Local pagination variables needed while printing */
typedef struct _page_info_t {
  NSRect scaledBounds;       /* View's rect scaled by the user specified scale
                                and page fitting */
  NSRect paperBounds;        /* Print area of a page in default user space, possibly
                                rotated if printing Landscape */
  NSRect sheetBounds;        /* Print area of a sheet in default user space */
  NSSize paperSize;          /* Size of the paper */
  int first, last;           /* first and last page to print */
  double pageScale;          /* Scaling determined from page fitting */
  double printScale;         /* User specified scaling */
  double nupScale;           /* Scale required to fit nup pages on the sheet */
  int    nup;                /* Number of pages to print on a sheet */
  int    nupColumns, nupRows;
  NSSize pageSize;
  BOOL   sheetTurned;
  NSPrintingOrientation orient;
  int    pageDirection;      /* NSPrintPageDirection */
} page_info_t;


@interface NSPrintOperation (TrulyPrivate)
- (BOOL) _runOperation;
- (void) _setupPrintInfo;
- (void)_printOperationDidRun:(NSPrintOperation *)printOperation 
                   returnCode:(NSInteger)returnCode
                  contextInfo:(void *)contextInfo;
- (void) _runModalOperation: (NSValue *)context;
- (void) _finishModalOperation: (NSDictionary *)result;
- (void) _cleanUpAfterOperation;
- (void) _printPaginateWithInfo: (page_info_t *)info 
                     knowsRange: (BOOL)knowsRange;
- (NSArray *) _pageRectsWithInfo: (page_info_t *)info;
- (void) _print;
@end






@interface NSView (NSPrintOperation)
- (void) _displayPageInRect: (NSRect)pageRect
                   withInfo: (page_info_t)info
	     knowsPageRange: (BOOL)knowsPageRange;
@end

@interface NSView (NPrintOperationPrivate)
- (void) _endSheet;
- (void) _cleanupPrinting;
@end



static NSString *NSPrintOperationThreadKey = @"NSPrintOperationThreadKey";

/**
  <unit>
  <heading>Class Description</heading>
  <p>
  NSPrintOperation controls printing of an NSView. When invoked normally
  it will (optionally) display a standard print panel (NSPrintPanel), and
  based on the information entered by the user here as well as information
  about page layout (see NSPageLayout) tells the NSView to print it's 
  contents. NSPrintOperation works with the NSView to paginate the output
  into appropriately sized and oriented pages and finally delivers the result
  to the appropriate place, whether it be a printer, and PostScript file,
  or another output.
  </p>
  </unit>
*/ 
@implementation NSPrintOperation

//
// Class methods
//
+ (void)initialize
{
  if (self == [NSPrintOperation class])
    {
      // Initial version
      [self setVersion:1];
    }
}

//
// Creating and Initializing an NSPrintOperation Object
//
+ (NSPrintOperation *)EPSOperationWithView:(NSView *)aView
                                insideRect:(NSRect)rect
                                    toData:(NSMutableData *)data
{
  return [self EPSOperationWithView: aView        
               insideRect: rect
               toData: data
               printInfo: nil];
}

+ (NSPrintOperation *)EPSOperationWithView:(NSView *)aView        
                                insideRect:(NSRect)rect
                                    toData:(NSMutableData *)data
                                 printInfo:(NSPrintInfo *)aPrintInfo
{
  return AUTORELEASE([[GSEPSPrintOperation alloc] initWithView: aView
                                                  insideRect: rect
                                                  toData: data
                                                  printInfo: aPrintInfo]);
}

+ (NSPrintOperation *)EPSOperationWithView:(NSView *)aView        
                                insideRect:(NSRect)rect
                                    toPath:(NSString *)path
                                 printInfo:(NSPrintInfo *)aPrintInfo
{
  return AUTORELEASE([[GSEPSPrintOperation alloc] initWithView: aView        
                                                  insideRect: rect
                                                  toPath: path
                                                  printInfo: aPrintInfo]);
}

+ (NSPrintOperation *)printOperationWithView:(NSView *)aView
{
  return [self printOperationWithView: aView
               printInfo: nil];
}

+ (NSPrintOperation *)printOperationWithView:(NSView *)aView
                                   printInfo:(NSPrintInfo *)aPrintInfo
{
  return AUTORELEASE([[GSPrintOperation alloc] initWithView: aView
                                               printInfo: aPrintInfo]);
}

+ (NSPrintOperation *)PDFOperationWithView:(NSView *)aView 
                                insideRect:(NSRect)rect 
                                    toData:(NSMutableData *)data
{
  return [self PDFOperationWithView: aView 
               insideRect: rect 
               toData: data 
               printInfo: nil];
}

+ (NSPrintOperation *)PDFOperationWithView:(NSView *)aView 
                                insideRect:(NSRect)rect 
                                    toData:(NSMutableData *)data 
                                 printInfo:(NSPrintInfo*)aPrintInfo
{
  return AUTORELEASE([[GSPDFPrintOperation alloc] 
                         initWithView: aView 
                         insideRect: rect 
                         toData: data 
                         printInfo: aPrintInfo]);
}

+ (NSPrintOperation *)PDFOperationWithView:(NSView *)aView 
                                insideRect:(NSRect)rect 
                                    toPath:(NSString *)path 
                                 printInfo:(NSPrintInfo*)aPrintInfo
{
  return AUTORELEASE([[GSPDFPrintOperation alloc] 
                         initWithView: aView 
                         insideRect: rect 
                         toPath: path 
                         printInfo: aPrintInfo]);
}

//
// Setting the Print Operation
//
/** Returns the NSPrintOperation object that is currently performing
    a print operation (if any).
*/
+ (NSPrintOperation *)currentOperation
{
  NSMutableDictionary *dict = [[NSThread currentThread] threadDictionary];

  return (NSPrintOperation*)[dict objectForKey: NSPrintOperationThreadKey];
}

/** Set the current NSPrintOperation to the supplied operation
    object. As this is currently implemented, if a NSPrintOperation
    is currently running, that operation is lost (along with any
    associated context), so be careful to call this only when there is
    no current operation.
*/
+ (void)setCurrentOperation:(NSPrintOperation *)operation
{
  NSMutableDictionary *dict = [[NSThread currentThread] threadDictionary];

  if (operation == nil)
    [dict removeObjectForKey: NSPrintOperationThreadKey];
  else
    [dict setObject: operation forKey: NSPrintOperationThreadKey];
}

//
// Instance methods
//
//
// Creating and Initializing an NSPrintOperation Object
//

- (id)initEPSOperationWithView:(NSView *)aView
                    insideRect:(NSRect)rect
                        toData:(NSMutableData *)data
                     printInfo:(NSPrintInfo *)aPrintInfo
{
  RELEASE(self);
  
  return [[GSEPSPrintOperation alloc] initWithView: aView        
                                      insideRect: rect
                                      toData: data
                                      printInfo: aPrintInfo];
}

- (id)initWithView:(NSView *)aView
         printInfo:(NSPrintInfo *)aPrintInfo
{
  RELEASE(self);
  
  return [[GSPrintOperation alloc] initWithView: aView
                                   printInfo: aPrintInfo];
}

- (NSRect) _printingRect
{
  return _rect;
}

- (void) dealloc
{
  /* Close any abandoned context before attempting to remove its output. */
  DESTROY(_context);
  [self _removeTemporaryOutputFile];
  RELEASE(_print_info);
  RELEASE(_view);  
  RELEASE(_data);
  TEST_RELEASE(_print_panel);  
  TEST_RELEASE(_accessory_view);  
  TEST_RELEASE(_path);  
  TEST_RELEASE(_job_style_hint);  

  [super dealloc];
}

//
// Determining the Type of Operation
//
/** Returns YES if the receiver is performing an operation whose output
    is EPS format.
*/
- (BOOL)isEPSOperation
{
  return NO;
}

- (BOOL)isCopyingOperation
{
  return NO;
}

//
// Controlling the User Interface
//
/** Returns the NSPrintPanel associated with the receiver.
 */
- (NSPrintPanel *)printPanel
{
  if (_print_panel == nil)
    ASSIGN(_print_panel, [NSPrintPanel printPanel]); 

  return _print_panel;
}

/** Returns YES if the reciever display an NSPrintPanel and other information
    when running a print operation. */
- (BOOL)showPanels
{
  return [self showsPrintPanel] && [self showsProgressPanel];
}

/** Sets the NSPrintPanel used by the receiver obtaining and displaying
    printing information from/to the user.
*/
- (void)setPrintPanel:(NSPrintPanel *)panel
{
  ASSIGN(_print_panel, panel);
}

/** Use this to set whether a print panel is displayed during a printing
    operation. If set to NO, then the receiver uses information that
    was previously set and does not display any status information about the
    progress of the printing operation.
*/
- (void)setShowPanels:(BOOL)flag
{
  [self setShowsPrintPanel: flag];
  [self setShowsProgressPanel: flag];
}

- (BOOL)showsPrintPanel
{
  return _flags.show_print_panel;
}

- (void)setShowsPrintPanel:(BOOL)flag
{
  _flags.show_print_panel = flag;
}

- (BOOL)showsProgressPanel
{
  return _flags.show_progress_panel;
}

- (void)setShowsProgressPanel:(BOOL)flag
{
  _flags.show_progress_panel = flag;
}


/** Returns the accessory view used by the NSPrintPanel associated with
    the receiver.
*/
- (NSView *)accessoryView
{
  return _accessory_view;
}

/** Set the accessory view used by the NSPrintPanel associated with the
    receiver.
*/
- (void)setAccessoryView:(NSView *)aView
{
  ASSIGN(_accessory_view, aView);
}

//
// Managing the drawing Context
//
/** This method is used by the print operation to create a special
   graphics context for use while running the print operation.
*/
- (NSGraphicsContext*)createContext
{
  [self subclassResponsibility: _cmd];
  return nil;
}

/** Returns the graphic contexts used by the print operation.
*/
- (NSGraphicsContext *)context
{
  return _context;
}

/** This method is used by the print operation to destroy the special
    graphic context used while running the print operation.
*/
- (void)destroyContext
{
  DESTROY(_context);
}

//
// Page Information
//
/** Returns the page currently being printing. Returns 0 if no page
    is currently being printed
*/
- (int)currentPage
{
  return _currentPage;
}

/** Returns the page order of printing.
*/
- (NSPrintingPageOrder)pageOrder
{
  return _page_order;
}

/** Set the page order used when printing.
 */
- (void)setPageOrder:(NSPrintingPageOrder)order
{
  _page_order = order;
}

//
// Running a Print Operation
//
/** Called by the print operation after it has finished running a printing
    operation.
*/
- (void)cleanUpOperation
{
  [self _removeTemporaryOutputFile];
  /* Do not disturb a newer current operation. */
  NS_DURING
    {
      if ([NSPrintOperation currentOperation] == nil
          || [NSPrintOperation currentOperation] == self)
        [[self printPanel] orderOut: self];
    }
  NS_HANDLER
    {
      NSLog(@"Print-panel cleanup failed: %@", localException);
    }
  NS_ENDHANDLER
  _currentPage = 0;
  if ([NSPrintOperation currentOperation] == self)
    [NSPrintOperation setCurrentOperation: nil];
}

/** Called by the print operation to deliver the results of the printing
    operation. This might include sending the output to a printer, a file
    or a previewing program. Returns YES if the output was delivered 
    sucessfully.
*/
- (BOOL)deliverResult
{
  return NO;
}


/** Call this message to run the print operation on a view. This includes
    (optionally) displaying a print panel and working with the NSView to
    paginate and draw the contents of the view.
*/
- (BOOL)runOperation
{
  BOOL result = NO;
  NSPrintPanel *panel = nil;

  RETAIN(self);
  NS_DURING
    {
      NSInteger button = NSOKButton;
      if ([self showsPrintPanel])
        {
          panel = [self printPanel];
          [panel setAccessoryView: _accessory_view];
          [self _setupPrintInfo];
          button = [panel runModalWithPrintInfo: _print_info];
        }
      if (button == NSOKButton && [self _runOperation])
        result = [self deliverResult];
    }
  NS_HANDLER
    {
      result = NO;
      NSLog(@"Printing failed: %@", localException);
    }
  NS_ENDHANDLER
  NS_DURING
    {
      [panel setAccessoryView: nil];
    }
  NS_HANDLER
    {
      NSLog(@"Print-panel cleanup failed: %@", localException);
    }
  NS_ENDHANDLER
  [self _cleanUpAfterOperation];
  RELEASE(self);
  return result;
}


/** Run a print operation modally with respect to a window.
 */
- (void)runOperationModalForWindow: (NSWindow *)docWindow 
                          delegate: (id)delegate 
                    didRunSelector: (SEL)didRunSelector 
                       contextInfo:(void *)contextInfo
{
  NSMutableDictionary *dict;
  NSPrintPanel *panel;

  RETAIN(self);
  _flags.modal_started = NO;
  dict = [_print_info dictionary];
  [dict removeObjectForKey: @"GSModalRunSelector"];
  [dict removeObjectForKey: @"GSModalRunDelegate"];
  if (delegate != nil && didRunSelector != NULL)
    {
      /* Save the selector so we can use it later */
      dict = [_print_info dictionary];
      [dict setObject: [NSValue value: &didRunSelector withObjCType: @encode(SEL)]
               forKey: @"GSModalRunSelector"];
      [dict setObject: delegate
               forKey: @"GSModalRunDelegate"];
    }

  if ([self showsPrintPanel] == NO)
    {
      [self _printOperationDidRun: self returnCode: NSOKButton
                      contextInfo: contextInfo];
      RELEASE(self);
      return;
    }
  panel = nil;
  NS_DURING
    {
      panel = [self printPanel];
      [panel setAccessoryView: _accessory_view];
      [self _setupPrintInfo];
      [panel beginSheetWithPrintInfo: _print_info
                  modalForWindow: docWindow 
                        delegate: self 
                  didEndSelector: 
                          @selector(_printOperationDidRun:returnCode:contextInfo:)
                      contextInfo: contextInfo];
    }
  NS_HANDLER
    {
      NSLog(@"Could not run print panel: %@", localException);
      if (!_flags.modal_started)
        [self _printOperationDidRun: self returnCode: NSCancelButton contextInfo: contextInfo];
    }
  NS_ENDHANDLER
  NS_DURING
    {
      [panel setAccessoryView: nil];
    }
  NS_HANDLER
    {
      NSLog(@"Print-panel cleanup failed: %@", localException);
    }
  NS_ENDHANDLER
  RELEASE(self);
}

- (BOOL)canSpawnSeparateThread
{
  return _flags.can_spawn_separate_thread;
}

- (void)setCanSpawnSeparateThread:(BOOL)flag
{
  _flags.can_spawn_separate_thread = flag;
}

- (NSString *) jobStyleHint
{
  return _job_style_hint;
}

- (void)setJobStyleHint:(NSString *)hint
{
  ASSIGN(_job_style_hint, hint);
}

/** Return the custom job title, or the printing view's title. */
- (NSString *)jobTitle
{
  NSString *title = [[_print_info dictionary] objectForKey: @"GSPrintJobTitle"];

  return title != nil ? title : [_view printJobTitle];
}

/** Copy a custom title. Passing nil restores the printing view's title. */
- (void)setJobTitle:(NSString *)title
{
  /* Keep this in the operation's private copy of the print settings to avoid
     changing the instance layout used by printing bundles. */
  if (title != nil)
    {
      NSString *copy = [title copy];

      [[_print_info dictionary] setObject: copy forKey: @"GSPrintJobTitle"];
      RELEASE(copy);
    }
  else
    [[_print_info dictionary] removeObjectForKey: @"GSPrintJobTitle"];
}

//
// Getting the NSPrintInfo Object
//
/** Returns the NSPrintInfo object associated with the receiver.
*/
- (NSPrintInfo *)printInfo
{
  return _print_info;
}

/** Set the NSPrintInfo object associated with the receiver.
 */
- (void)setPrintInfo:(NSPrintInfo *)aPrintInfo
{
  NSString *title = RETAIN([[_print_info dictionary]
    objectForKey: @"GSPrintJobTitle"]);

  if (aPrintInfo == nil)
    aPrintInfo = [NSPrintInfo sharedPrintInfo];

  ASSIGNCOPY(_print_info, aPrintInfo);
  [self setJobTitle: title];
  RELEASE(title);
}

//
// Getting the NSView Object
//
/** Return the view that is the being printed.
*/
- (NSView *)view
{
  return _view;
}

@end


@implementation NSPrintOperation (Private)

/* Keep error UI on the main thread, including errors from printing bundles. */
- (void) _showPrintingError: (NSString *)message
{
  if (![NSThread isMainThread])
    {
      [self performSelectorOnMainThread: @selector(_showPrintingError:)
                             withObject: message waitUntilDone: YES];
      return;
    }
  NSRunAlertPanel(_(@"Printing Error"), @"%@", _(@"OK"), nil, nil, message);
}

- (void) _setOutputFile: (NSString *)path temporary: (BOOL)temporary
{
  if (![_path isEqual: path])
    [self _removeTemporaryOutputFile];
  ASSIGNCOPY(_path, path);
  _flags.owns_output_file = temporary;
}

- (void) _setTemporaryOutputFileWithExtension: (NSString *)extension
{
  NSString *name = [@"GSPrint-" stringByAppendingString:
    [[NSProcessInfo processInfo] globallyUniqueString]];

  [self _setOutputFile: [NSTemporaryDirectory() stringByAppendingPathComponent:
    [name stringByAppendingPathExtension: extension]] temporary: YES];
}

- (void) _removeTemporaryOutputFile
{
  if (_flags.owns_output_file && _path != nil)
    {
      NSFileManager *manager = [NSFileManager defaultManager];

      NS_DURING
        {
          if (![manager fileExistsAtPath: _path]
              || [manager removeFileAtPath: _path handler: nil])
            _flags.owns_output_file = NO;
          else
            NSLog(@"Could not remove temporary print file %@", _path);
        }
      NS_HANDLER
        {
          NSLog(@"Could not remove temporary print file %@: %@", _path, localException);
        }
      NS_ENDHANDLER
    }
}

- (id) initWithView:(NSView *)aView
         insideRect:(NSRect)rect
             toData:(NSMutableData *)data
          printInfo:(NSPrintInfo *)aPrintInfo
{
  if ([NSPrintOperation currentOperation] != nil)
    {
      [NSException raise: NSPrintOperationExistsException
                   format: @"There is already a printoperation for this thread"];
    }

  ASSIGN(_view, aView);
  _rect = rect;
  ASSIGN(_data, data);
  _page_order = NSUnknownPageOrder;
  [self setShowsPrintPanel: NO];
  [self setShowsProgressPanel: NO];
  [self setPrintInfo: aPrintInfo];
  _path = nil;
  _currentPage = 0;

  [NSPrintOperation setCurrentOperation: self];
  return self;
}
@end

@implementation NSPrintOperation (TrulyPrivate)

- (void) _cleanUpAfterOperation
{
  /* Subclass or UI cleanup must not strand the thread-local operation or its
     temporary file, even when it raises an exception. */
  RETAIN(self);
  NS_DURING
    {
      [self cleanUpOperation];
    }
  NS_HANDLER
    {
      NSLog(@"Print-operation cleanup failed: %@", localException);
    }
  NS_ENDHANDLER
  [self _removeTemporaryOutputFile];
  _currentPage = 0;
  if ([NSPrintOperation currentOperation] == self)
    [NSPrintOperation setCurrentOperation: nil];
  RELEASE(self);
}

- (NSRect) _printingRect
{
  return _rect;
}


/* Private method to run the printing operation. Needs to create an
   autoreleaes pool to make sure the print context is destroyed before
   returning (which closes the print file.) */
- (BOOL) _runOperation
{
  BOOL result = NO;
  NSException *failure = nil;
  NSGraphicsContext *oldContext = RETAIN([NSGraphicsContext currentContext]);
  CREATE_AUTORELEASE_POOL(pool);

  NS_DURING
    {
      [self createContext];
      if (_context != nil)
        {
          if (_page_order == NSUnknownPageOrder)
            {
              if ([[[_print_info dictionary] objectForKey: NSPrintReversePageOrder] boolValue])
                _page_order = NSDescendingPageOrder;
              else
                _page_order = NSAscendingPageOrder;
            }
          [NSGraphicsContext setCurrentContext: _context];
          [self _print];
          result = YES;
        }
    }
  NS_HANDLER
    {
      ASSIGN(failure, localException);
    }
  NS_ENDHANDLER

  if (failure != nil)
    {
      NS_DURING
        {
          [_view _cleanupPrinting];
        }
      NS_HANDLER
        {
          NSLog(@"Print-view cleanup failed: %@", localException);
        }
      NS_ENDHANDLER
    }
  [NSGraphicsContext setCurrentContext: oldContext];
  NS_DURING
    {
      [self destroyContext];
    }
  NS_HANDLER
    {
      result = NO;
      if (failure == nil)
        ASSIGN(failure, localException);
      DESTROY(_context);
    }
  NS_ENDHANDLER
  RELEASE(pool);
  RELEASE(oldContext);
  if (failure != nil)
    {
      result = NO;
      NS_DURING
        {
          [self _showPrintingError:
            [NSString stringWithFormat: _(@"Printing error: %@"), failure]];
        }
      NS_HANDLER
        {
          NSLog(@"Printing failed: %@", failure);
        }
      NS_ENDHANDLER
      RELEASE(failure);
    }
  return result;
}

- (void) _setupPrintInfo
{
  BOOL knowsPageRange;
  NSRange viewPageRange = NSMakeRange(1, 0);
  NSMutableDictionary *dict = [_print_info dictionary];

  knowsPageRange = [_view knowsPageRange: &viewPageRange]; 
  if (knowsPageRange == YES)
    {
      int first = viewPageRange.location;
      int last = NSMaxRange(viewPageRange) - 1;
      [dict setObject: NSNUMBER(first) forKey: NSPrintFirstPage];
      [dict setObject: NSNUMBER(last) forKey: NSPrintLastPage];
    }
}

- (void)_printOperationDidRun:(NSPrintOperation *)printOperation 
                   returnCode:(NSInteger)returnCode
                  contextInfo:(void *)contextInfo
{
  NSValue *context = [NSValue valueWithPointer: contextInfo];

  _flags.modal_started = YES;
  if (returnCode != NSOKButton)
    {
      [self _finishModalOperation: [NSDictionary dictionaryWithObjectsAndKeys:
        NSNUMBER(NO), @"success", context, @"context", nil]];
    }
  else
    [self _runModalOperation: context];
}

- (void) _runModalOperation: (NSValue *)context
{
  /* NSView's printing state and coordinate caches are not thread-local.
     canSpawnSeparateThread is permission, not a requirement to use a worker. */
  if (![NSThread isMainThread])
    {
      [self performSelectorOnMainThread: @selector(_runModalOperation:)
                             withObject: context waitUntilDone: NO];
      if ([NSPrintOperation currentOperation] == self)
        [NSPrintOperation setCurrentOperation: nil];
      return;
    }
  CREATE_AUTORELEASE_POOL(pool);
  BOOL success = NO;
  NSDictionary *result;

  RETAIN(self);
  NS_DURING
    {
      NSPrintOperation *current = [NSPrintOperation currentOperation];

      /* A job queued from another thread must not replace an active job. */
      if (current == nil || current == self)
        {
          [NSPrintOperation setCurrentOperation: self];
          if ([self _runOperation])
            success = [self deliverResult];
        }
    }
  NS_HANDLER
    {
      NSLog(@"Printing failed: %@", localException);
    }
  NS_ENDHANDLER
  result = [NSDictionary dictionaryWithObjectsAndKeys:
    NSNUMBER(success), @"success", context, @"context", nil];
  [self _finishModalOperation: result];
  RELEASE(self);
  RELEASE(pool);
}

- (void) _finishModalOperation: (NSDictionary *)result
{
  id delegate;
  SEL didRunSelector = NULL;
  BOOL success = [[result objectForKey: @"success"] boolValue];
  void *contextInfo = [[result objectForKey: @"context"] pointerValue];
  NSMutableDictionary *dict;
  void (*didRun)(id, SEL, NSPrintOperation *, BOOL, void *);

  RETAIN(self);
  [self _cleanUpAfterOperation];
  dict = [_print_info dictionary];
  [[dict objectForKey: @"GSModalRunSelector"] getValue: &didRunSelector];
  delegate = RETAIN([dict objectForKey: @"GSModalRunDelegate"]);
  [dict removeObjectForKey: @"GSModalRunSelector"];
  [dict removeObjectForKey: @"GSModalRunDelegate"];
  if (delegate != nil && didRunSelector != NULL)
    {
      didRun = (void (*)(id, SEL, NSPrintOperation *, BOOL, void *))
        [delegate methodForSelector: didRunSelector];
      NS_DURING
        {
          didRun (delegate, didRunSelector, self, success, contextInfo);
        }
      NS_HANDLER
        {
          NSLog(@"Print completion callback failed: %@", localException);
        }
      NS_ENDHANDLER
    }
  RELEASE(delegate);
  RELEASE(self);
}




/*
static NSSize
scaleSize(NSSize size, double scale)
{
  size.height *= scale;
  size.width  *= scale;
  return size;
}
*/

static NSRect
scaleRect(NSRect rect, double scale)
{
  return NSMakeRect(NSMinX(rect) * scale,
                    NSMinY(rect) * scale,
                    NSWidth(rect) * scale,
                    NSHeight(rect) * scale);
}

/* 
 * Set up printable bounds, scaling and sheet layout.  Automatic page
 * boundaries are calculated separately, after applying these settings.
 */
- (void) _printPaginateWithInfo: (page_info_t *)info knowsRange: (BOOL)knowsRange
{
  NSMutableDictionary *dict;
  NSNumber *value;

  dict = [_print_info dictionary];
  info->paperSize = [_print_info paperSize];
  info->orient = [_print_info orientation];
  value = [dict objectForKey: NSPrintScalingFactor];
  if (value != nil)
    info->printScale = [value doubleValue];
  else
    info->printScale = 1.0;

  info->nup = [[dict objectForKey: NSPrintPagesPerSheet] intValue];
  info->nupScale = 1;
  if (info->nup < 1 || (info->nup > 1 && (((info->nup) & 0x1) == 1)))
    {
      /* Bad nup value */
      info->nup = 1;
      [dict setObject: NSNUMBER(1) forKey: NSPrintPagesPerSheet];
    }

  /* Subtract the margins from the paper size to get print boundary */
  info->paperBounds.size = info->paperSize;
  info->paperBounds.origin.x = [_print_info leftMargin];
  info->paperBounds.origin.y = [_print_info bottomMargin];
  info->paperBounds.size.width -= 
    ([_print_info rightMargin]+[_print_info leftMargin]);
  info->paperBounds.size.height -= 
    ([_print_info topMargin]+[_print_info bottomMargin]);

  if (info->orient == NSLandscapeOrientation)
    {
      /* Bounding box needs to be in default user space, but the bbox
         we get is rotated */
      info->sheetBounds = NSMakeRect(NSMinY(info->paperBounds), 
                                     NSMinX(info->paperBounds), 
                                     NSHeight(info->paperBounds), 
                                     NSWidth(info->paperBounds));
    }
  else
    {
      info->sheetBounds = info->paperBounds;
    }

  /* Save this for the view to look at */
  [dict setObject: [NSValue valueWithRect: info->paperBounds]
            forKey: @"NSPrintPaperBounds"];

  info->pageScale = 1; // default

  if (knowsRange == NO && !NSIsEmptyRect(_rect))
    {
      /* Fit the unscaled content. User scaling is independent of page
         fitting; including it here would cancel the requested scale. */
      if ([_print_info horizontalPagination] == NSFitPagination)
        info->pageScale  = info->paperBounds.size.width 
          / NSWidth(_rect);
      if ([_print_info verticalPagination] == NSFitPagination)
        info->pageScale = MIN(info->pageScale,
          NSHeight(info->paperBounds)/NSHeight(_rect));
    }
  info->scaledBounds = scaleRect(_rect, info->pageScale * info->printScale);

  info->pageSize = info->paperSize;
  info->nupColumns = 1;
  info->nupRows = 1;
  info->sheetTurned = NO;
  if (info->nup > 1)
    {
      NSSize page = info->paperSize;
      int turn;
      int columns;

      if (info->orient == NSLandscapeOrientation)
        info->sheetBounds = NSMakeRect(0, 0, page.height, page.width);
      else
        info->sheetBounds = NSMakeRect(0, 0, page.width, page.height);

      info->nupScale = 0;
      for (turn = 0; turn < 2; turn++)
        {
          NSSize sheet = turn ? NSMakeSize(page.height, page.width) : page;

          for (columns = 1; columns <= info->nup; columns++)
            {
              int rows = info->nup / columns;
              double scale;

              if (columns * rows != info->nup)
                {
                  continue;
                }
              scale = MIN(sheet.width / columns / page.width,
                          sheet.height / rows / page.height);
              if (scale > info->nupScale + 1e-9)
                {
                  info->nupScale = scale;
                  info->nupColumns = columns;
                  info->nupRows = rows;
                  info->sheetTurned = (turn == 1);
                }
            }
        }

      if (info->sheetTurned)
        {
          info->orient = (info->orient == NSPortraitOrientation) ?
            NSLandscapeOrientation : NSPortraitOrientation;
          info->paperSize = NSMakeSize(page.height, page.width);
          [_print_info setOrientation: info->orient];
        }
    }
  [dict setObject: [NSValue valueWithRect: info->sheetBounds]
            forKey: @"NSPrintSheetBounds"];

  if ([[dict objectForKey: NSPrintPageDirection] isEqual: @"Columns"])
    info->pageDirection = 1;
  else
    info->pageDirection = 0;
}

/* Compute the adjusted boundaries before selecting or ordering pages.  Width
   and height adjustment are independent axes in the NSView pagination API. */
- (NSArray *) _pageRectsWithInfo: (page_info_t *)info
{
  NSMutableArray *axes[2];
  NSMutableArray *pages = [NSMutableArray array];
  CGFloat scale = info->pageScale * info->printScale;
  int axis;
  NSUInteger outer, inner;

  if (NSIsEmptyRect(_rect))
    return pages;
  for (axis = 0; axis < 2; axis++)
    {
      CGFloat position = axis == 0 ? NSMinX(_rect) : NSMinY(_rect);
      CGFloat end = axis == 0 ? NSMaxX(_rect) : NSMaxY(_rect);
      CGFloat step = (axis == 0 ? NSWidth(info->paperBounds)
                                : NSHeight(info->paperBounds)) / scale;
      CGFloat fraction = axis == 0 ? [_view widthAdjustLimit]
                                    : [_view heightAdjustLimit];
      NSPrintingPaginationMode mode = axis == 0
        ? [_print_info horizontalPagination] : [_print_info verticalPagination];

      axes[axis] = [NSMutableArray array];
      fraction = MAX(0, MIN(1, fraction));
      if (!isfinite(step) || step <= 0)
        [NSException raise: NSInvalidArgumentException
                    format: @"Invalid printable page size or print scale"];
      while (position < end)
        {
          CGFloat proposed = mode == NSFitPagination
            ? end : MIN(end, position + step);
          CGFloat adjusted = proposed;
          CGFloat limit = proposed - fraction * (proposed - position);
          NSRect segment = NSZeroRect;

          if (mode != NSAutoPagination)
            adjusted = proposed;
          else if (axis == 0)
            [_view adjustPageWidthNew: &adjusted left: position
                                right: proposed limit: limit];
          else
            [_view adjustPageHeightNew: &adjusted top: position
                                 bottom: proposed limit: limit];
          /* A view must not prevent pagination from making progress. */
          if (!isfinite(adjusted) || adjusted <= position)
            adjusted = proposed;
          adjusted = MIN(proposed, MAX(limit, adjusted));
          /* Absorb rounding-sized tails into this page rather than emitting
             an almost empty extra page. Use the precision of CGFloat. */
          if (end - adjusted <= 8 * (sizeof(CGFloat) == sizeof(float)
                                    ? FLT_EPSILON : DBL_EPSILON)
                                * MAX(MAX(fabs(position), fabs(end)), step))
            adjusted = end;
          if (adjusted <= position)
            [NSException raise: NSInvalidArgumentException
                        format: @"Page boundary does not advance"];
          if (axis == 0)
            segment = NSMakeRect(position, 0, adjusted - position, 0);
          else
            segment = NSMakeRect(0, position, 0, adjusted - position);
          [axes[axis] addObject: [NSValue valueWithRect: segment]];
          position = adjusted;
          if (mode == NSClipPagination || mode == NSFitPagination)
            break;
        }
    }

  if ([axes[0] count] > INT_MAX / [axes[1] count])
    [NSException raise: NSInvalidArgumentException
                format: @"Too many pages in print operation"];
  for (outer = 0; outer < [axes[info->pageDirection == 1 ? 0 : 1] count]; outer++)
    {
      for (inner = 0; inner < [axes[info->pageDirection == 1 ? 1 : 0] count]; inner++)
        {
          NSRect x = [[axes[0] objectAtIndex:
            info->pageDirection == 1 ? outer : inner] rectValue];
          NSRect y = [[axes[1] objectAtIndex:
            info->pageDirection == 1 ? inner : outer] rectValue];

          [pages addObject: [NSValue valueWithRect:
            NSMakeRect(x.origin.x, y.origin.y, x.size.width, y.size.height)]];
        }
    }
  return pages;
}

- (void) _print
{
  int i, dir;
  BOOL knowsPageRange, allPages;
  NSRange viewPageRange = NSMakeRange(1, 0);
  NSMutableDictionary *dict;
  NSNumber *value;
  page_info_t info;
  NSArray *pageRects = nil;
  
  dict = [_print_info dictionary];

  /* Setup pagination */
  knowsPageRange = [_view knowsPageRange: &viewPageRange]; 
  [self _printPaginateWithInfo: &info knowsRange: knowsPageRange];
  if (knowsPageRange == NO)
    {
      pageRects = [self _pageRectsWithInfo: &info];
      viewPageRange = NSMakeRange(1, [pageRects count]);
    }

  [dict setObject: NSNUMBER(viewPageRange.length)
           forKey: @"NSPrintTotalPages"];
  value = [dict objectForKey: NSPrintAllPages];
  if (value != nil)
    allPages = [value boolValue];
  else
    allPages = YES;
  if (allPages == YES)
    {
      info.first = viewPageRange.location;
      info.last = NSMaxRange(viewPageRange) - 1;
    }
  else
    {
      value = [dict objectForKey: NSPrintFirstPage];
      if (value != nil)
	info.first = [value intValue];
      else 
	info.first = 1;

      value = [dict objectForKey: NSPrintLastPage];
      if (value != nil)
	info.last  = [value intValue];
      else
	info.last  = INT_MAX;

      info.first = MAX(info.first, (int)viewPageRange.location);
      info.first = MIN(info.first, (int)(NSMaxRange(viewPageRange) - 1));
      info.last = MAX(info.last, info.first);
      info.last = MIN(info.last, (int)(NSMaxRange(viewPageRange) - 1));
      viewPageRange = NSMakeRange(info.first, (info.last-info.first)+1);
    }
  [dict setObject: NSFNUMBER(info.nupScale) forKey: @"NSNupScale"];
  [dict setObject: NSNUMBER(info.first) forKey: NSPrintFirstPage];
  [dict setObject: NSNUMBER(info.last) forKey: NSPrintLastPage];
  NSDebugLLog(@"NSPrinting", @"Printing pages %d to %d", 
              info.first, info.last);
  NSDebugLLog(@"NSPrinting", @"Printing rect %@, scaled %@",
              NSStringFromRect(_rect),
              NSStringFromRect(info.scaledBounds));

  if (_page_order == NSDescendingPageOrder)
    {
      _currentPage = info.last;
      dir = -1;
    }
  else
    {
      _currentPage = info.first;
      dir = 1;
    }

  /* Print the header information */
  [_view beginDocument];

  /* Print each page */
  i = 0;
  while (i < (info.last - info.first + 1))
    {
      NSRect pageRect;

      if (knowsPageRange == YES)
        {
          pageRect = [_view rectForPage: _currentPage];
        }
      else
        {
          pageRect = [[pageRects objectAtIndex: _currentPage - 1] rectValue];
        }

      NSDebugLLog(@"NSPrinting", @" current page %d, rect %@", 
                  _currentPage, NSStringFromRect(pageRect));
      if (NSIsEmptyRect(pageRect))
        break;

      /* Draw using our special view routine */
      [_view _displayPageInRect: pageRect
	     withInfo: info
	     knowsPageRange: knowsPageRange];
             
      i++;
      _currentPage += dir;
    } /* Print each page */
  
  /* Make sure we end the sheet */
  if (info.nup > 1 && (info.last - info.first) % info.nup != info.nup - 1)
    {
      [_view drawSheetBorderWithSize: info.sheetBounds.size];
      [_view _endSheet];
      DPSgrestore([self context]);
    }
  [_view endDocument];

  /* Setup/reset for next time */
  [dict setObject: NSNUMBER(info.last) forKey: NSPrintLastPage];
  if (info.sheetTurned)
    {
      info.orient = (info.orient == NSPortraitOrientation) ? 
        NSLandscapeOrientation : NSPortraitOrientation;
      [_print_info setOrientation: info.orient];
    }
}

@end

@implementation NSView (NSPrintOperation)

- (void) _displayPageInRect: (NSRect)pageRect
                   withInfo: (page_info_t)info
	     knowsPageRange: (BOOL)knowsPageRange
{
  int currentPage;
  int numberOnSheet;
  CGFloat xoffset, yoffset, scale;
  NSPoint location;
  NSPrintOperation *printOp = [NSPrintOperation currentOperation];
  NSGraphicsContext *ctxt = [printOp context];

  currentPage = [printOp currentPage];
  numberOnSheet = (currentPage - info.first) % info.nup;

  /* Begin a sheet (i.e. a physical page in Postscript terms). If 
     nup > 1 then this occurs only once every nup pages */
  if (numberOnSheet == 0)
    {
      NSString *label;
      NSRect boundsForPage = info.sheetBounds;

      if (knowsPageRange && info.nup == 1)
	{
	  boundsForPage = pageRect;
	}

      label = nil;
      if (info.nup == 1)
        label = [NSString stringWithFormat: @"%d", currentPage];

      DPSgsave(ctxt);
      [self beginPage: floor((currentPage - info.first)/info.nup)+1
            label: label
            bBox: boundsForPage
            fonts: nil];
      if (info.orient == NSLandscapeOrientation)
        {
          DPSrotate(ctxt, 90);
          DPStranslate(ctxt, 0, -info.paperSize.height);
        }
      
      /* End page setup for multi page */
      if (info.nup != 1)
        {
          [self addToPageSetup];
          [self endPageSetup];
        }
    }

  if (info.nup != 1)
    {
      int column = numberOnSheet % info.nupColumns;
      int row = numberOnSheet / info.nupColumns;
      CGFloat cellWidth = info.paperSize.width / info.nupColumns;
      CGFloat cellHeight = info.paperSize.height / info.nupRows;
      CGFloat width = info.pageSize.width * info.nupScale;
      CGFloat height = info.pageSize.height * info.nupScale;

      DPSgsave(ctxt);
      DPStranslate(ctxt,
                   column * cellWidth + (cellWidth - width) / 2,
                   info.paperSize.height - (row + 1) * cellHeight
                   + (cellHeight - height) / 2);
      DPSscale(ctxt, info.nupScale, info.nupScale);
    }

  DPSgsave(ctxt);

  scale = info.pageScale * info.printScale;
  /* The view supplies a position in paper coordinates. The default
     implementation includes margins; adding them here would double them
     and would also displace an application's explicit placement override. */
  location = [self locationOfPrintRect: scaleRect(pageRect, scale)];

  /* Begin a logical page */
  [self beginPageInRect: pageRect atPlacement: location];
  if (scale != 1.0)
    DPSscale(ctxt, scale, scale);

  /* FIXME: Why is this needed? Shouldn't the flip be handled by the lockFocus method? */
  if ([self isFlipped])
    {
      NSAffineTransformStruct ats = { 1, 0, 0, -1, 0, NSHeight(_bounds) };
      NSAffineTransform *matrix, *flip;

      flip = [NSAffineTransform new];
      matrix = [NSAffineTransform new];
      if (_boundsMatrix != nil)
        {
          [matrix prependTransform: _boundsMatrix];
        }
      /*
       * The flipping process must result in a coordinate system that
       * exactly overlays the original. To do that, we must translate
       * the origin by the height of the view.
       */
      [flip setTransformStruct: ats];
      [matrix prependTransform: flip];
      [matrix concat];
      RELEASE(flip);
      RELEASE(matrix);
      yoffset = NSHeight(_frame) - NSMaxY(pageRect);
    }
  else
    yoffset = 0 - NSMinY(pageRect);

  /* Translate so the rect we're printing is on the page */
  xoffset = 0 - NSMinX(pageRect);
  DPStranslate(ctxt, xoffset, yoffset);

  /* End page setup for single page */
  if (info.nup == 1)
    {
      [self addToPageSetup];
      [self endPageSetup];
    }

  /* Do the actual drawing */
  [self displayRectIgnoringOpacity: pageRect inContext: ctxt];

  /* End a logical page */
  // FIXME: Attempt to get the coordinates of the page border correct.
  DPSgrestore(ctxt);
  DPSgsave(ctxt);
  [self drawPageBorderWithSize: info.paperBounds.size];
  [self endPage];
  DPSgrestore(ctxt);
  if (info.nup != 1)
    {
      DPSgrestore(ctxt);
    }

  /* End a physical page */
  if (numberOnSheet == info.nup - 1)
    {
      [self drawSheetBorderWithSize: info.sheetBounds.size];
      [self _endSheet];
      DPSgrestore(ctxt);
    }
}

@end
