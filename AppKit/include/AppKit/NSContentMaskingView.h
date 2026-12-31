// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSView.h>

@interface NSContentMaskingView : NSView {
@private
    NSView *content;                            // 0x218
    float _contentMaskEquivalencePriority;
    id _contentConstraints;
    id _maskConstraints;
}
@property (nonatomic, retain) NSView *contentView;
@property (nonatomic, retain) NSView *maskView;
@property (nonatomic) float contentMaskEquivalencePriority;
- (instancetype)initWithFrame:(NSRect)frame;
@end
