// SPDX-License-Identifier: MIT
#import <AppKit/NSTextPlaceholderAttachment.h>
#import <Foundation/NSDictionary.h>
@implementation _NSTextPlaceholderAttachment
- (NSRange)attachmentRange { return _attachmentRange; }
- (void)setAttachmentRange:(NSRange)range { _attachmentRange = range; }
- (NSDictionary *)typingAttributesBeforeInsertion { return _typingAttributesBeforeInsertion; }
- (void)setTypingAttributesBeforeInsertion:(NSDictionary *)attributes { _typingAttributesBeforeInsertion = [attributes copy]; }
@end
