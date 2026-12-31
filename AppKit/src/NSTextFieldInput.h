// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSTextField.h>

@class NSText;

@protocol PearsTextFieldInputSource <NSObject>
- (NSString *)charactersForKeyEvent:(id)event;
@end

void PearsTextFieldInputSelectText(NSTextField *field, id sender);

// Private first-window input surface. Keep these methods out of NSTextField's
// public compatibility header until the Tahoe field-editor bridge is present.
@interface NSTextField (PearsInput)
@property (nonatomic) NSRange selectedRange;
- (void)setFieldEditor:(NSText *)editor;
- (NSText *)fieldEditor;
- (void)setInputSourceCharacters:(NSString *)characters;
- (void)setInputSourceCharactersForKeyCode:(unsigned short)keyCode characters:(NSString *)characters;
- (void)setInputSourceTranslator:(id<PearsTextFieldInputSource>)translator;
- (BOOL)hasInputSourceTranslator;
- (void)setMarkedText:(id)text selectedRange:(NSRange)range replacementRange:(NSRange)replacementRange;
- (void)unmarkText;
- (BOOL)hasMarkedText;
- (NSRange)markedRange;
- (void)insertText:(id)text;
- (void)deleteBackward:(id)sender;
- (void)deleteForward:(id)sender;
- (void)doCommandBySelector:(SEL)selector;
@end
