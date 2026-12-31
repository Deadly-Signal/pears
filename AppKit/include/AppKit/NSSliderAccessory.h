// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSView.h>

@class NSImage;
@class NSSlider;
@class NSSliderAccessoryBehavior;
@class NSCoder;

@protocol NSSliderAccessoryContainer;

@interface NSSliderAccessory : NSObject <NSCoding> {
@private
    id _content;
    __weak id _container;
    NSSliderAccessoryBehavior *_behavior;
    signed char _enabled;
}

+ (instancetype)accessoryWithImage:(NSImage *)image;
- (instancetype)init;
- (instancetype)initWithImage:(NSImage *)image;
@property (nonatomic, readonly, copy) NSImage *_image;
@property (nonatomic, weak) NSSlider *enclosingSlider;
@property (nonatomic, weak) id<NSSliderAccessoryContainer> container;
@property (nonatomic, copy) NSSliderAccessoryBehavior *behavior;
@property (nonatomic, getter=isEnabled) signed char enabled;
@property (nonatomic, readonly, getter=repeatsOnLongPress) signed char repeatsOnLongPress;
@property (nonatomic, readonly) NSSize preferredSize;
@property (nonatomic, readonly) NSSize intrinsicContentSize;
@property (nonatomic, readonly) NSView *view;
- (void)setView:(NSView *)view;
- (void)drawWithFrame:(NSRect)frame;
- (void)drawRect:(NSRect)frame;
- (BOOL)isAccessibilityElement;
- (BOOL)accessibilityPerformPress;
- (id)accessibilityLabel;
- (id)accessibilityValue;
- (NSRect)accessibilityFrame;
- (void)encodeWithCoder:(id)coder;
- (instancetype)initWithCoder:(id)coder;
@end
