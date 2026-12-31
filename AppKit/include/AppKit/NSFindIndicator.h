// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSGeometry.h>

@class NSArray;
@class NSView;
@class NSWindow;
@class NSTextFinder;
@protocol NSFindIndicatorDelegate;

@interface NSFindIndicator : NSObject {
@private
    NSTextFinder *_textFinder;
    NSView *_view;
    id<NSFindIndicatorDelegate> _delegate;
    NSWindow *_parentWindow;
    id _contentDrawer;
    id _completionHandler;
    id _imageProvider;
    NSArray *_rects;
    NSRect _bounds;
    double _animationInProgress;
    id _invoker;
    signed char _usesThreadedAnimation;
    double _startTime;
    id _windows;
    signed char _shouldFade;
    signed char _visible;
}
@property (retain) NSTextFinder *textFinder;
@property (copy) id imageProvider;
@property (retain) NSWindow *parentWindow;
@property (copy) NSArray *rects;
@property (getter=isVisible) BOOL visible;
@property (assign) id<NSFindIndicatorDelegate> delegate;
@property BOOL usesThreadedAnimation;
@property (retain) NSView *view;
@property (copy) id contentDrawer;
@property (copy) id completionHandler;
- (void)updateWithRects:(NSArray *)rects;
- (void)pulseAndFade:(BOOL)fade;
- (void)pulseWithFade:(BOOL)fade andDissolve:(BOOL)dissolve;
- (void)dissolve;
- (void)recognizerWillBeginAnimation:(id)animation;
- (void)recognizerDidUpdateAnimation:(id)animation;
- (void)recognizerDidCompleteAnimation:(id)animation;
- (void)recognizerDidCancelAnimation:(id)animation;
- (void)recognizerDidDismissAnimation:(id)animation;
+ (void)beginDrawing;
+ (void)endDrawing;
+ (BOOL)isDrawing;
@end
