// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSControl.h>

@class NSImage;
@class NSSymbolContentTransition;
@class NSSymbolEffectOptions;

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
@property (nonatomic, copy) NSString *title;
@property (nonatomic) NSInteger state;
@property (nonatomic, getter=isBordered) BOOL bordered;
@property (nonatomic, strong) NSImage *image;
@end
