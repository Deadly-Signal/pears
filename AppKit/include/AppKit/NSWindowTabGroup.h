// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>

@class NSArray;
@class NSWindow;
@class NSString;

@interface NSWindowTabGroup : NSObject {
@private
    NSString *_identifier;
}
- (instancetype)initWithTabbingIdentifier:(NSString *)identifier;
@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, getter=isTabBarEnabled) BOOL tabBarEnabled;
@property (nonatomic) BOOL shouldShowTabBarWithOneItem;
@property (nonatomic, readonly, copy) NSArray *windows;
@property (nonatomic, getter=isOverviewVisible) BOOL overviewVisible;
@property (nonatomic, readonly, getter=isTabBarVisible) BOOL tabBarVisible;
@property (nonatomic, weak) NSWindow *selectedWindow;
- (void)addWindow:(NSWindow *)window;
- (void)insertWindow:(NSWindow *)window atIndex:(NSInteger)index;
- (void)removeWindow:(NSWindow *)window;
- (id)plusTab;
@end
