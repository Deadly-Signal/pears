// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSGlassEffectView.h>

@interface NSGlassView : NSGlassEffectView
+ (NSColor *)_intelligentLightTintColor;
- (instancetype)initWithFrame:(NSRect)frame;
@end
