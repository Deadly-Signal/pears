// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSView.h>
@class NSTouchBarRangeView;
@interface NSTouchBarRangeBackdropView : NSView { id _parentView; }
@property (weak) NSTouchBarRangeView *parentView;
@end
