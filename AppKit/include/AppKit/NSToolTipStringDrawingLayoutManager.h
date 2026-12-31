// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/Foundation.h>
#import <Foundation/NSGeometry.h>
@class NSLayoutManager;
@interface NSToolTipStringDrawingLayoutManager : NSObject {
@private
    NSDictionary *_wrappingAttributes;
    NSLayoutManager *_layoutManager;
}
@property(readonly, retain) NSDictionary *wrappingAttributes;
+ (id)sharedToolTipStringDrawingLayoutManager;
+ (CGSize)sizeForDisplayingAttributedString:(NSAttributedString **)string;
- (CGSize)_sizeWithSize:(CGSize)size attributedString:(NSAttributedString **)string;
@end
