// SPDX-License-Identifier: MIT
#import <AppKit/NSTokenAttachment.h>
@interface _NSTextPlaceholderAttachment : NSTextAttachment {
    NSDictionary *_typingAttributesBeforeInsertion;
    NSRange _attachmentRange;
}
@property (nonatomic) NSRange attachmentRange;
@property (copy, nonatomic) NSDictionary *typingAttributesBeforeInsertion;
@end
