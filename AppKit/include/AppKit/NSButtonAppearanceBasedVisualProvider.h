// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSGeometry.h>
#import <AppKit/NSEdgeInsets.h>
@class NSButton, NSButtonCell, NSButtonBezelConfiguration, NSView;
@interface NSButtonAppearanceBasedVisualProvider : NSObject {
@private
    NSButtonCell *_buttonCell;
    NSButton *_button;
    NSButtonBezelConfiguration *_bezelConfiguration;
    NSView *_backgroundView;
    NSView *_visualEffectView;
    NSView *_imageView;
    NSView *_textField;
    NSView *_accessoryWidgetView;
    NSMutableArray *_animatingOutImageViews;
    NSMutableArray *_animatingOutTextFields;
    struct { NSSize frameSize; unsigned long long scalableAxes; double baselineOffset; NSEdgeInsets alignmentRectInsets; NSEdgeInsets idealContentInsets; NSEdgeInsets maximumContentInsets; } _cachedArtworkMetrics;
    struct { NSRect boundingRect; double firstBaselineOffsetFromTop; double lastBaselineOffsetFromTop; } _cachedUnconstrainedTitleMetrics;
    struct { NSRect boundingRect; double firstBaselineOffsetFromTop; double lastBaselineOffsetFromTop; } _cachedUnconstrainedAlternateTitleMetrics;
    unsigned int _drawingFocusRing:1;
    unsigned int _subclassNeedsLegacyBorderlessTitleRect:1;
    unsigned int _subclassDisallowsTitleMetricCaching:1;
    unsigned int _subclassOverridesDrawingRectForBounds:1;
    unsigned int _inFunctionRow:1;
    unsigned int _inMetricsAppearance:1;
    unsigned int _buttonOverridesUpdateLayer:1;
}
+ (instancetype)visualProviderForButtonCell:(NSButtonCell *)cell;
- (instancetype)init;
- (void)attachToButton:(NSButton *)button;
- (void)detach;
- (void)layout;
- (void)drawWithFrame:(NSRect)frame inView:(NSView *)view;
- (void)drawBezelWithFrame:(NSRect)frame inView:(NSView *)view;
- (void)drawImage:(id)image withFrame:(NSRect)frame inView:(NSView *)view;
- (NSRect)imageRectForBounds:(NSRect)bounds coordinateSpace:(id)space;
- (NSRect)titleRectForBounds:(NSRect)bounds coordinateSpace:(id)space;
@property (readonly, weak) NSButton *button;
@property NSButtonCell *buttonCell;
@end
