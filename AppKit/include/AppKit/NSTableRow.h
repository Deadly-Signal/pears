// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>

@class NSTableView, NSView;

@interface NSTableRow : NSObject {
@private
    NSTableView *_tableView;
    long long _row;
}
+ (instancetype)tableRow:(NSInteger)row ofTableView:(NSTableView *)tableView;
- (instancetype)initWithRow:(NSInteger)row ofTableView:(NSTableView *)tableView;
@property (nonatomic, readonly) NSInteger row;
@property (nonatomic, readonly, weak) NSTableView *tableView;
- (NSView *)viewAtColumn:(NSInteger)column;
- (void)performIfShowingActionButtons:(void (^)(void))block;
@end
