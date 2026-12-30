// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSMatrix.h>
#import <Foundation/NSArray.h>

@class NSCell;

// NSForm's Tahoe layout is inherited from NSMatrix; its extra per-entry state
// lives in associated storage so this compatibility class adds no ivars.
@interface NSForm : NSMatrix
- (id)addEntry:(NSString *)title;
- (NSInteger)indexOfSelectedItem;
- (id)insertEntry:(NSString *)title atIndex:(NSInteger)index;
- (void)removeEntryAtIndex:(NSInteger)index;
- (void)setEntryWidth:(CGFloat)width;
- (CGFloat)entryWidth;
- (void)setInterlineSpacing:(CGFloat)spacing;
- (CGFloat)interlineSpacing;
- (NSCell *)cellAtIndex:(NSInteger)index;
- (NSCell *)cellOfColumn:(NSInteger)column;
- (NSCell *)entryAtIndex:(NSInteger)index;
- (void)setTitle:(NSString *)title ofEntry:(NSInteger)index;
@end
