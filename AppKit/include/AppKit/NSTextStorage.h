// SPDX-License-Identifier: MIT
#pragma once

// Corrected local declaration of the staged AppKit NSTextStorage header, whose
// delegate declaration lacks a return type and fails under -Werror.
#import <Foundation/NSArray.h>
#import <Foundation/NSAttributedString.h>
#import <Foundation/NSRange.h>

@class NSLayoutManager;

@interface NSTextStorage : NSMutableAttributedString <NSCoding> {
@protected
    id _delegate;
    NSMutableArray *_layoutManagers;
    int _changeInLength;
    unsigned int _editedMask;
    NSRange _editedRange;
    int _beginEditing;
}
- (id)delegate;
- (void)setDelegate:(id)delegate;
- (NSArray *)layoutManagers;
- (NSInteger)changeInLength;
- (NSUInteger)editedMask;
- (NSRange)editedRange;
- (void)addLayoutManager:(NSLayoutManager *)layoutManager;
- (void)removeLayoutManager:(NSLayoutManager *)layoutManager;
- (void)processEditing;
- (void)edited:(NSUInteger)editedMask range:(NSRange)range changeInLength:(NSInteger)delta;
@end
