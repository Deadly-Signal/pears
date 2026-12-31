// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSString.h>
#import <Foundation/NSArray.h>

@class NSAttributedString;
@class NSColor;
@class NSImage;

NS_ASSUME_NONNULL_BEGIN

@interface NSTabBarItem : NSObject <NSSecureCoding> {
@private
    NSString *_label;
    NSAttributedString *_attributedTitle;
    NSString *_toolTip;
    NSArray *_accessoryViews;
    NSImage *_image;
    NSColor *_themeColor;
    signed char _pinned;
    signed char _showIcon;
    signed char _hideTab;
}
@property (nonatomic, copy, nullable) NSString *label;
@property (nonatomic, copy, nullable) NSAttributedString *attributedTitle;
@property (nonatomic, copy, nullable) NSString *toolTip;
@property (nonatomic, retain, nullable) NSImage *image;
@property (nonatomic, copy, nullable) NSColor *themeColor;
@property (nonatomic, getter=isPinned) signed char pinned;
@property (nonatomic) signed char showIcon;
@property (nonatomic) signed char hideTab;
@property (nonatomic, copy, nullable) NSArray *accessoryViews;
@end

NS_ASSUME_NONNULL_END
