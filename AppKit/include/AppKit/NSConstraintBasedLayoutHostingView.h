// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSView.h>
@interface _NSConstraintBasedLayoutHostingView : NSView
@property(nonatomic, retain) NSView *hostedView;
- (instancetype)initWithHostedView:(NSView *)view;
- (NSSize)sizeThatFits:(NSSize)size;
- (void)sizeToFit;
@end
