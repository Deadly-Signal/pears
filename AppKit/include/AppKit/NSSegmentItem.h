// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSGeometry.h>

@class NSImage;
@class NSMenu;
@class NSString;
@class NSArray;

@interface NSSegmentItem : NSObject <NSCopying, NSCoding> {
@private
    double _fullWidth, _shrinkage;
    NSRect _imageRect, _labelRect, _menuIndRect;
    long long _toolTipTag;
    NSImage *_alternateImage;
    NSImage *_image;
    NSString *_label;
    NSMenu *_menu;
    long long _tag;
    NSString *_toolTip;
    double _width;
    struct { unsigned int needsRecalc : 1; } _flags;
    signed char highlighted, selected, disabled, showsMenuIndicator, mouseInside;
    signed char inactiveStateDisablesRollovers, showsBadge, animating, _rollover;
    double width;
    long long index, highlightState;
    unsigned long long imageScaling;
    long long springLoadingHighlight, textAlignment;
    NSImage *image;
    NSImage *alternateImage;
    NSImage *imageToDraw;
    NSString *label;
    NSMenu *menu;
    NSString *toolTip;
    long long toolTipTag, tag, badgeValue;
    NSString *accessibilityLabel;
    NSString *accessibilityIdentifier;
    NSArray *accessibilityUserInputLabels;
    id _symbolConfiguration;
}
@property double width;
@property (retain) NSImage *image;
@property (retain) NSImage *alternateImage;
@property (copy) NSString *label;
@property (retain) NSMenu *menu;
@property (copy) NSString *toolTip;
@property long long toolTipTag;
@property long long tag;
@property signed char selected;
@property signed char disabled;
@property signed char highlighted;
@property long long index;
@property (copy) NSString *accessibilityLabel;
@property (copy) NSString *accessibilityIdentifier;
@property (copy) NSArray *accessibilityUserInputLabels;
@property long long badgeValue;
@property unsigned long long imageScaling;
@property long long textAlignment;
@property signed char showsMenuIndicator;
@property signed char rollover;
@property (weak) id target;
@property SEL action;
@property (getter=isEnabled) BOOL enabled;
@end
