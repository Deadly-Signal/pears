// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSGeometry.h>
#import <Foundation/NSRange.h>

@class NSArray, NSDictionary, NSAttributedString, NSString, NSTextAttachment;

@interface NSTextPlaceholder : NSObject {
@protected
    id _owner;
    id _text;
    signed char _committed;
    id _internal;
    id _attachment;
    NSRange _placeholderRange;
    NSArray *_rects;
}
@property (readonly, nonatomic) NSArray *rects;
@property (nonatomic, retain) NSTextAttachment *attachment;
@property (nonatomic) NSRange placeholderRange;
@property (nonatomic, retain) id owner;
@property (readonly) NSAttributedString *attributedStringValue;
@property (readonly) signed char committed;
- (instancetype)initWithIdentifier:(NSString *)identifier text:(id)text
                           doCommit:(BOOL)commit;
- (NSString *)identifier;
- (void)commit;
- (void)setText:(id)text doCommit:(BOOL)commit;
- (void)setRects:(NSArray *)rects;
@end
