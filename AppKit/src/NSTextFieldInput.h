// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSTextField.h>

void PearsTextFieldInputSelectText(NSTextField *field, id sender);

// Private first-window input surface. Keep these methods out of NSTextField's
// public compatibility header until the Tahoe field-editor bridge is present.
@interface NSTextField (PearsInput)
@property (nonatomic) NSRange selectedRange;
- (void)setMarkedText:(id)text selectedRange:(NSRange)range replacementRange:(NSRange)replacementRange;
- (void)unmarkText;
- (BOOL)hasMarkedText;
- (NSRange)markedRange;
- (void)insertText:(id)text;
- (void)deleteBackward:(id)sender;
- (void)deleteForward:(id)sender;
- (void)doCommandBySelector:(SEL)selector;
@end
