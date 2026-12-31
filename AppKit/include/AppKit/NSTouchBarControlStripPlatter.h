// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSView.h>
@class NSColor;
@interface NSTouchBarControlStripPlatter : NSView {
    double _platterCornerRadius; NSColor *_platterColor;
}
@property (copy) NSString *identifier;
@property (nonatomic) double cornerRadius;
@property (copy) NSColor *platterColor;
- (void)prepareForReuse;
- (void)applyLayoutAttributes:(id)attributes;
@end
