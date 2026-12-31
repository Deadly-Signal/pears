// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
#import <Foundation/NSRange.h>
@class NSAttributedString;
@class NSUUID;
@interface NSWritingToolsCoordinatorContext : NSObject {
@private
    id _wtContext;
    NSRange _range;
}
@property (retain, setter=_setWTContext:) id wtContext;
@property (readonly, copy) NSAttributedString *attributedString;
@property (readonly) NSRange range;
@property (readonly) NSUUID *identifier;
@property (readonly) NSRange resolvedRange;
- (instancetype)initWithAttributedString:(NSAttributedString *)string range:(NSRange)range;
@end
