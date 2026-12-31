// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSWindow.h>
@class CALayer;
@interface _NSBorderlessLayerTreeProjectionWindow : NSWindow
@property (nonatomic, readonly) CALayer *rootLayer;
- (instancetype)initWithContentRect:(NSRect)rect;
- (void)orderWindow:(NSInteger)window relativeTo:(NSInteger)other;
- (BOOL)_ignoredForScripting;
@end
