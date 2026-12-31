// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSView.h>
@class NSBezierPath;
@class NSUUID;
@interface NSWritingToolsUnderlineView : NSView {
@private
    NSBezierPath *_maskBezierPath;
    NSView *_gradientSuperview;
    NSUUID *_suggestionUUID;
    double _fadeBeginTime;
}
@property (retain) NSBezierPath *maskBezierPath;
@property (weak) NSView *gradientSuperview;
@property (copy) NSUUID *suggestionUUID;
@property double fadeBeginTime;
- (void)animateToVisible:(signed char)visible withBeginTime:(double)time completionBlock:(id)completion;
@end
