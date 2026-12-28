/* Private launcher for the speech service bundles.
   Copyright (C) 2026 Free Software Foundation, Inc.
   Author: Gregory Casamento <greg.casamento@gmail.com>

   This file is part of the GNUstep GUI Library.

   This library is free software; you can redistribute it and/or
   modify it under the terms of the GNU Lesser General Public License
   as published by the Free Software Foundation; either version 2 of
   the License, or (at your option) any later version.

   This library is distributed in the hope that it will be useful,
   but WITHOUT ANY WARRANTY; without even the implied warranty of
   MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
   Lesser General Public License for more details.

   You should have received a copy of the GNU Lesser General Public
   License along with this library; see the file COPYING.LIB.
*/

#import <Foundation/NSArray.h>
#import <Foundation/NSBundle.h>
#import <Foundation/NSEnumerator.h>
#import <Foundation/NSException.h>
#import <Foundation/NSPathUtilities.h>
#import <Foundation/NSString.h>
#import <Foundation/NSTask.h>

/* Resolve the executable through NSBundle so that flattened and
   architecture-specific service layouts both work.  These servers use
   their own NSConnection protocols, not Services menu requests. */
static BOOL
GSSpeechServerLaunch(NSString *name)
{
  NSArray *paths = NSSearchPathForDirectoriesInDomains(NSLibraryDirectory,
    NSAllDomainsMask, YES);
  NSEnumerator *enumerator = [paths objectEnumerator];
  NSString *path;

  while ((path = [enumerator nextObject]) != nil)
    {
      NSBundle *bundle;
      NSString *executable;

      path = [path stringByAppendingPathComponent: @"Services"];
      path = [path stringByAppendingPathComponent:
        [name stringByAppendingPathExtension: @"service"]];
      bundle = [NSBundle bundleWithPath: path];
      executable = [bundle executablePath];
      if (executable != nil)
        {
          BOOL launched = NO;

          NS_DURING
            {
              launched = [NSTask launchedTaskWithLaunchPath: executable
                arguments: [NSArray array]] != nil;
            }
          NS_HANDLER
            {
              NSLog(@"Unable to launch speech service %@: %@",
                path, localException);
            }
          NS_ENDHANDLER;
          return launched;
        }
    }
  NSLog(@"Unable to find speech service %@.service", name);
  return NO;
}

