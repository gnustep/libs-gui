#include "Testing.h"

#include <AppKit/AppKit.h>

@interface NSOpenPanel (TypedPathTest)
- (NSMatrix *) lastColumnMatrix;
- (void) typeString: (NSString *)s;
- (void) browseInto: (NSString *)name;
- (BOOL) canOpen;
- (NSString *) openedFile;
@end

@implementation NSOpenPanel (TypedPathTest)

- (NSMatrix *) lastColumnMatrix
{
  return [_browser matrixInColumn: [_browser lastColumn]];
}

- (void) typeString: (NSString *)s
{
  NSTextView *editor;
  NSDictionary *info;
  NSNotification *n;

  editor = [[NSTextView alloc] initWithFrame: NSMakeRect(0, 0, 100, 20)];
  [editor setString: s];
  info = [NSDictionary dictionaryWithObject: editor forKey: @"NSFieldEditor"];
  n = [NSNotification notificationWithName: NSControlTextDidChangeNotification
                                    object: _form
                                  userInfo: info];
  [self controlTextDidChange: n];
  [editor release];
}

- (void) browseInto: (NSString *)name
{
  NSMatrix *m = [self lastColumnMatrix];
  NSInteger row;

  for (row = 0; row < [m numberOfRows]; row++)
    {
      if ([[[m cellAtRow: row column: 0] stringValue] isEqualToString: name])
        {
          [m selectCellAtRow: row column: 0];
          [_browser doClick: m];
          return;
        }
    }
}

- (BOOL) canOpen
{
  return [_okButton isEnabled];
}

- (NSString *) openedFile
{
  if (![self canOpen])
    {
      return nil;
    }
  [self ok: nil];
  return [self filename];
}

@end

int main(int argc, char **argv)
{
  NSAutoreleasePool *arp = [NSAutoreleasePool new];
  NSFileManager *fm = [NSFileManager defaultManager];
  NSOpenPanel *p;
  NSString *dir;
  NSString *sub;
  NSString *hidden;
  NSString *missing;
  NSMatrix *m;

  START_SET("NSOpenPanel typed path")

  NS_DURING
  {
    [NSApplication sharedApplication];
  }
  NS_HANDLER
  {
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      {
        SKIP("It looks like GNUstep backend is not yet installed")
      }
  }
  NS_ENDHANDLER

  dir = [NSTemporaryDirectory() stringByAppendingPathComponent:
    [NSString stringWithFormat: @"typedPath-%d", (int)getpid()]];
  sub = [dir stringByAppendingPathComponent: @"sub"];
  hidden = [dir stringByAppendingPathComponent: @".hidden-folder"];
  missing = [dir stringByAppendingPathComponent: @"missing"];
  [fm createDirectoryAtPath: sub
    withIntermediateDirectories: YES attributes: nil error: NULL];
  [fm createDirectoryAtPath: hidden
    withIntermediateDirectories: YES attributes: nil error: NULL];
  [[NSData data] writeToFile: [dir stringByAppendingPathComponent: @"alpha"]
                  atomically: NO];
  [[NSData data] writeToFile: [dir stringByAppendingPathComponent: @"beta"]
                  atomically: NO];
  [[NSData data] writeToFile: [sub stringByAppendingPathComponent: @"beta"]
                  atomically: NO];
  [[NSData data] writeToFile: [sub stringByAppendingPathComponent: @"gamma"]
                  atomically: NO];
  [[NSData data] writeToFile: [hidden stringByAppendingPathComponent: @"beta"]
                  atomically: NO];

  p = [NSOpenPanel openPanel];
  [p setShowsHiddenFiles: NO];
  [p setResolvesAliases: NO];
  [p setDirectory: dir];

  [p typeString: [dir stringByAppendingPathComponent: @"beta"]];
  m = [p lastColumnMatrix];
  PASS_EQUAL([[m selectedCell] stringValue], @"beta",
    "typing the path of a file selects the file")

  [p typeString: [dir stringByAppendingPathComponent: @"alp"]];
  m = [p lastColumnMatrix];
  PASS_EQUAL([[m selectedCell] stringValue], @"alpha",
    "typing the start of a file name after a folder selects the file")

  [p typeString: [sub stringByAppendingPathComponent: @"gamma"]];
  m = [p lastColumnMatrix];
  PASS_EQUAL([[m selectedCell] stringValue], @"gamma",
    "typing the path of a file in another folder selects the file")
  PASS_EQUAL([p directory], sub,
    "typing the path of a file shows the folder it is in")
  PASS_EQUAL([p openedFile], [sub stringByAppendingPathComponent: @"gamma"],
    "the file whose path was typed is opened")

  [p setDirectory: dir];
  [p typeString: [dir stringByAppendingPathComponent: @"alpha"]];
  [p typeString: [missing stringByAppendingPathComponent: @"beta"]];
  PASS([[p lastColumnMatrix] selectedCell] == nil,
    "typing a path in a missing folder clears the selection")
  PASS(![p canOpen], "typing a path in a missing folder disables Open")
  PASS([p openedFile] == nil,
    "typing a path in a missing folder opens no file of the same name")

  [p typeString: [dir stringByAppendingPathComponent: @"beta"]];
  PASS_EQUAL([p openedFile], [dir stringByAppendingPathComponent: @"beta"],
    "correcting an invalid path opens the file")

  [p setDirectory: dir];
  [p browseInto: @"sub"];
  [p typeString: [dir stringByAppendingPathComponent: @"beta"]];
  m = [p lastColumnMatrix];
  PASS_EQUAL([[m selectedCell] stringValue], @"beta",
    "typing a path after browsing into a subfolder selects the file")
  PASS_EQUAL([p openedFile], [dir stringByAppendingPathComponent: @"beta"],
    "typing a path after browsing opens the file in the typed folder")

  [p setDirectory: dir];
  [p typeString: [sub stringByAppendingPathComponent: @"beta"]];
  PASS_EQUAL([p openedFile], [sub stringByAppendingPathComponent: @"beta"],
    "typing a path opens the file of that name in the typed folder")

  [p setDirectory: dir];
  [p typeString: [hidden stringByAppendingPathComponent: @"beta"]];
  PASS([[p lastColumnMatrix] selectedCell] == nil && ![p canOpen],
    "typing a path in a folder the browser does not show selects nothing")

  [fm removeItemAtPath: dir error: NULL];

  END_SET("NSOpenPanel typed path")

  [arp release];
  return 0;
}
