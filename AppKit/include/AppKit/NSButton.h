// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSControl.h>
@class NSMenuItem;
#import <AppKit/NSImageView.h>

@class NSImage;
@class NSAttributedString;
@class NSSound;
@class NSSymbolContentTransition;
@class NSSymbolEffectOptions;

typedef NSUInteger NSCellImagePosition;
enum {
    NSNoImage = 0,
    NSImageOnly = 1,
    NSImageLeft = 2,
    NSImageRight = 3,
    NSImageBelow = 4,
    NSImageAbove = 5,
    NSImageOverlaps = 6,
    NSImageLeading = 7,
    NSImageTrailing = 8,
};

typedef unsigned long long NSBezelStyle;
enum {
    NSBezelStyleAutomatic = 0,
    NSRoundedBezelStyle = 1,
    NSRegularSquareBezelStyle = 2,
    NSThickSquareBezelStyle = 3,
    NSThickerSquareBezelStyle = 4,
    NSDisclosureBezelStyle = 5,
    NSShadowlessSquareBezelStyle = 6,
    NSCircularBezelStyle = 7,
    NSTexturedSquareBezelStyle = 8,
    NSHelpButtonBezelStyle = 9,
    NSSmallSquareBezelStyle = 10,
    NSTexturedRoundedBezelStyle = 11,
    NSRoundRectBezelStyle = 12,
    NSRecessedBezelStyle = 13,
    NSRoundedDisclosureBezelStyle = 14,
    NSInlineBezelStyle = 15,
    NSBezelStyleRounded = NSRoundedBezelStyle,
    NSBezelStyleRegularSquare = NSRegularSquareBezelStyle,
    NSBezelStyleDisclosure = NSDisclosureBezelStyle,
    NSBezelStyleShadowlessSquare = NSShadowlessSquareBezelStyle,
    NSBezelStyleCircular = NSCircularBezelStyle,
    NSBezelStyleTexturedSquare = NSTexturedSquareBezelStyle,
    NSBezelStyleHelpButton = NSHelpButtonBezelStyle,
    NSBezelStyleSmallSquare = NSSmallSquareBezelStyle,
    NSBezelStyleTexturedRounded = NSTexturedRoundedBezelStyle,
    NSBezelStyleRoundRect = NSRoundRectBezelStyle,
    NSBezelStyleRecessed = NSRecessedBezelStyle,
    NSBezelStyleRoundedDisclosure = NSRoundedDisclosureBezelStyle,
    NSBezelStyleInline = NSInlineBezelStyle,
    NSBezelStylePush = 1,
    NSBezelStyleFlexiblePush = 2,
    NSBezelStyleToolbar = 11,
    NSBezelStyleAccessoryBarAction = 12,
    NSBezelStyleAccessoryBar = 13,
    NSBezelStyleBadge = 12,
};

typedef NSUInteger NSButtonType;
enum {
    NSButtonTypeMomentaryPushIn = 0,
    NSButtonTypePushOnPushOff = 1,
    NSButtonTypeToggle = 2,
    NSButtonTypeSwitch = 3,
    NSButtonTypeRadio = 4,
    NSButtonTypeMomentaryChange = 5,
    NSButtonTypeOnOff = 6,
    NSButtonTypeMomentaryLight = 7,
    NSButtonTypeAccelerator = 8,
    NSButtonTypeMultiLevelAccelerator = 9,
};

// Button state is stored out of line; Tahoe's NSButton ivars stay at the same
// offsets and its instance size remains 640 bytes.
@interface NSButton : NSControl {
@private
    NSView *_contentView;
    NSInteger _material;
    unsigned int _observingInTableSelection : 1;
    unsigned int _observingToolbarRolloverState : 1;
    unsigned int _hasExplicitMaterialSet : 1;
    NSSymbolContentTransition *_symbolContentTransition;
    NSSymbolEffectOptions *_symbolContentTransitionOptions;
}

- (instancetype)initWithFrame:(NSRect)frame;
+ (instancetype)buttonWithTitle:(NSString *)title target:(id)target action:(SEL)action;
+ (instancetype)buttonWithImage:(NSImage *)image target:(id)target action:(SEL)action;
+ (instancetype)buttonWithTitle:(NSString *)title image:(NSImage *)image
                         target:(id)target action:(SEL)action;
+ (instancetype)checkboxWithTitle:(NSString *)title target:(id)target action:(SEL)action;
+ (instancetype)radioButtonWithTitle:(NSString *)title target:(id)target action:(SEL)action;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *alternateTitle;
@property (nonatomic, copy) NSAttributedString *attributedTitle;
@property (nonatomic, copy) NSAttributedString *attributedAlternateTitle;
@property (nonatomic) NSInteger state;
@property (nonatomic) NSButtonType buttonType;
@property (nonatomic) BOOL allowsMixedState;
@property (nonatomic) BOOL alwaysEnablesRadioButtonExclusivity;
@property (nonatomic, getter=isBordered) BOOL bordered;
@property (nonatomic, getter=isTransparent) BOOL transparent;
@property (nonatomic) BOOL showsBorderOnlyWhileMouseInside;
@property (nonatomic) NSBezelStyle bezelStyle;
@property (nonatomic, strong) NSImage *image;
@property (nonatomic, strong) NSImage *alternateImage;
@property (nonatomic, strong) NSSound *sound;
@property (nonatomic) NSCellImagePosition imagePosition;
@property (nonatomic) NSImageScaling imageScaling;
@property (nonatomic) NSUInteger controlSize;
@property (nonatomic, copy) NSString *keyEquivalent;
@property (nonatomic) NSUInteger keyEquivalentModifierMask;
@property (nonatomic) double periodicDelay;
@property (nonatomic) double periodicInterval;
- (void)getPeriodicDelay:(float *)delay interval:(float *)interval;
- (void)setPeriodicDelay:(float)delay interval:(float)interval;
- (void)setNextState;
- (void)highlight:(BOOL)highlight;
- (BOOL)performKeyEquivalent:(id)event;
- (void)performClick:(id)sender;
@end
