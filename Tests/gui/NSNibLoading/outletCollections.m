/* Outlet collection runtime regression tests.
 * Copyright (C) 2026 Free Software Foundation, Inc.
 * Author: Gregory Casamento <greg.casamento@gmail.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */
#import "Testing.h"
#import <Foundation/Foundation.h>
#import <GNUstepGUI/GSXibLoading.h>

@interface CollectionOwner : NSObject
{
  NSArray *items;
}

- (NSArray *) items;
- (void) setItems: (NSArray *)value;

@end

@implementation CollectionOwner

- (NSArray *) items
{
  return items;
}

- (void) setItems: (NSArray *)value
{
  ASSIGNCOPY(items, value);
}

- (void) dealloc
{
  DESTROY(items);
  DEALLOC;
}

@end

int main(void)
{
  START_SET("Outlet collection connectors")
  CollectionOwner *owner = AUTORELEASE([[CollectionOwner alloc] init]);
  id first = [NSMutableString stringWithString: @"member"];
  id second = [NSMutableString stringWithString: @"member"];
  GSOutletCollectionConnector *connector = AUTORELEASE(
    [[GSOutletCollectionConnector alloc] init]);

  [connector setSource: owner];
  [connector setLabel: @"items"];
  [connector setDestination: first];
  [connector establishConnection];
  [connector setDestination: second];
  [connector establishConnection];
  PASS([[owner items] count] == 2
    && [[owner items] objectAtIndex: 0] == first
    && [[owner items] objectAtIndex: 1] == second,
    "members accumulate through a copying setter in connection order")
  PASS([connector destination] == second,
    "establishing the connection preserves the individual endpoint")
  [connector establishConnection];
  PASS([[owner items] count] == 2, "reconnecting a member does not duplicate it")

  NSNibOutletConnector *ordinary = AUTORELEASE(
    [[NSNibOutletConnector alloc] init]);
  NSArray *replacement = [NSArray arrayWithObject: first];
  [ordinary setSource: owner];
  [ordinary setDestination: replacement];
  [ordinary setLabel: @"items"];
  [ordinary establishConnection];
  PASS([[owner items] isEqual: replacement],
    "ordinary outlets continue to replace their value")

  [connector setSource: nil];
  NSData *data = [NSArchiver archivedDataWithRootObject: connector];
  id decoded = [NSUnarchiver unarchiveObjectWithData: data];
  PASS([decoded isKindOfClass: [GSOutletCollectionConnector class]]
    && [[decoded label] isEqual: @"items"] && [decoded destination] != nil,
    "unkeyed archives retain the collection connector and member")
  data = [NSKeyedArchiver archivedDataWithRootObject: connector];
  decoded = [NSKeyedUnarchiver unarchiveObjectWithData: data];
  PASS([decoded isKindOfClass: [GSOutletCollectionConnector class]]
    && [[decoded label] isEqual: @"items"] && [decoded destination] != nil,
    "keyed archives retain the collection connector and member")
  END_SET("Outlet collection connectors")
  return 0;
}
