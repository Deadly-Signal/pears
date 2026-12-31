// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSView.h>
#import <Foundation/NSString.h>

@interface NSAdaptiveAppearanceView : NSView {
@private
    signed char animatesAppearanceTransitions;  // 0x218
    double lightThreshold;                      // 0x220
    double darkThreshold;                       // 0x228
    double _luma;                               // 0x230
}
@property (nonatomic) signed char animatesAppearanceTransitions;
@property (nonatomic) signed char windowServerAware;
@property (nonatomic, copy) NSString *groupName;
@property (nonatomic, readonly) double lightThreshold;
@property (nonatomic, readonly) double darkThreshold;
@property (nonatomic) double _luma;
- (instancetype)initWithFrame:(NSRect)frame;
- (void)backdropLayer:(id)layer didChangeLuma:(double)luma;
@end
