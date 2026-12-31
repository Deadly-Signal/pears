// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSGeometry.h>

@class NSAttributedString;
@class NSImage;
@class NSString;
@class NSView;
@class NSWindow;
@class NSTabBarItem;

@interface NSWindowTab : NSObject {
@private
    NSString *_title;
    NSAttributedString *_attributedTitle;
    NSString *_toolTip;
    NSImage *_image;
    NSView *_accessoryView;
    NSTabBarItem *_tabBarItem;
    __weak NSWindow *_window;
    signed char _showIcon;
}
@property (nonatomic, weak) NSWindow *window;
@property (nonatomic, copy) NSImage *image;
@property (nonatomic) signed char showIcon;
@property (nonatomic, readonly) NSTabBarItem *tabBarItem;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSAttributedString *attributedTitle;
@property (nonatomic, copy) NSString *toolTip;
@property (nonatomic, strong) NSView *accessoryView;
@property (nonatomic) NSSize minimumSize;
@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, getter=isSelected) BOOL selected;
@property (nonatomic) BOOL closeButtonVisible;
@end
