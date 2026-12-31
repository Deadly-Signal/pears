// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSView.h>

@class NSAppearance;
@class NSColor;
@class NSView;

struct NSScrollPocketState {
    _Bool x0;
    _Bool x1;
    double x2;
};

@interface NSScrollPocket : NSView
@property (nonatomic) long long edge;
@property (nonatomic) long long style;
@property (nonatomic, retain) NSAppearance *appearanceBias;
@property (nonatomic) signed char prefersSolidColorHardPocket;
@property (nonatomic) signed char _showSeparatorsOnHardPocket;
@property (nonatomic, readonly) NSView *captureView;
@property (nonatomic, retain) NSColor *captureColor;
@property (nonatomic) signed char allowsColorSchemeAdaptivity;
- (void)addElement:(NSView *)element;
- (void)addElement:(NSView *)element ofStyle:(long long)style;
- (void)removeElement:(NSView *)element;
- (void)addElementContainer:(NSView *)container;
- (void)removeElementContainer:(NSView *)container;
- (void)setState:(struct NSScrollPocketState)state animated:(BOOL)animated;
@end
