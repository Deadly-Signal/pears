// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSTextStorage.h>

@interface NSSubTextStorage : NSTextStorage {
@private
    NSTextStorage *_parent;
    NSRange _range;
    signed char _releasing;
    signed char _editing;
}
- (instancetype)initWithTextStorage:(NSTextStorage *)storage range:(NSRange)range;
- (NSRange)range;
- (NSTextStorage *)textStorage;
- (void)setTextStorage:(NSTextStorage *)storage;
- (id)_subtextStorageFromRange:(NSRange)range;
- (BOOL)allowsOriginalFontMetricsOverride;
- (void)processEditingForTextStorage:(id)storage edited:(NSUInteger)edited range:(NSRange)range changeInLength:(NSInteger)length invalidatedRange:(NSRange)invalidatedRange;
- (void)textStorage:(id)storage edited:(NSUInteger)edited range:(NSRange)range changeInLength:(NSInteger)length invalidatedRange:(NSRange)invalidatedRange;
@end
