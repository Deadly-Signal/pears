// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSRange.h>
#import <Foundation/NSAttributedString.h>

@class NSUndoManager;
@class NSTextStorage;

@interface NSUndoTextOperation : NSObject {
@protected
    NSRange _affectedRange;
    NSUndoManager *_undoManager;
    NSTextStorage *_textStorage;
}
@property (nonatomic) NSRange affectedRange;
@property (nonatomic) NSUndoManager *undoManager;
- (instancetype)initWithAffectedRange:(NSRange)range textStorage:(id)storage undoManager:(id)manager;
- (instancetype)initWithAffectedRange:(NSRange)range layoutManager:(id)manager undoManager:(id)undoManager;
- (id)firstTextViewForTextStorage:(id)storage;
- (BOOL)isSupportingCoalescing;
- (void)undoRedo:(id)redo;
@end

@interface NSUndoTyping : NSUndoTextOperation {
@private
    NSRange _replacementRange;
    NSMutableAttributedString *_attributedString;
}
- (instancetype)initWithAffectedRange:(NSRange)range textStorage:(id)storage undoManager:(id)manager replacementRange:(NSRange)replacementRange;
- (instancetype)initWithAffectedRange:(NSRange)range layoutManager:(id)layoutManager undoManager:(id)manager replacementRange:(NSRange)replacementRange;
- (BOOL)coalesceAffectedRange:(NSRange)range replacementRange:(NSRange)replacementRange selectedRange:(NSRange)selectedRange text:(id)text;
- (BOOL)isSupportingCoalescing;
- (void)undoRedo:(id)redo;
@end

@interface NSUndoReplaceCharacters : NSUndoTextOperation {
@private
    NSRange _replacementRange;
    NSAttributedString *_attributedString;
}
- (instancetype)initWithAffectedRange:(NSRange)range textStorage:(id)storage undoManager:(id)manager replacementRange:(NSRange)replacementRange;
- (instancetype)initWithAffectedRange:(NSRange)range layoutManager:(id)layoutManager undoManager:(id)manager replacementRange:(NSRange)replacementRange;
- (void)undoRedo:(id)redo;
@end

@interface NSUndoSetAttributes : NSUndoTextOperation {
@private
    id _attributes;
}
- (instancetype)initWithAffectedRange:(NSRange)range textStorage:(id)storage undoManager:(id)manager;
- (void)undoRedo:(id)redo;
@end
