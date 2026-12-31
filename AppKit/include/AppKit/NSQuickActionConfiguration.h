// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
@class NSArray, NSDictionary, NSMapTable;
@interface _NSQuickActionConfiguration : NSObject {
@private
    id _presentation;
    NSDictionary *_indexByIdentifier;
    NSMapTable *_activePreferences;
}
- (instancetype)initWithPresentation:(id)presentation;
- (void)setOrderedQuickActions:(NSArray *)actions;
- (void)setActive:(signed char)active forQuickAction:(id)action;
- (void)save;
@end
