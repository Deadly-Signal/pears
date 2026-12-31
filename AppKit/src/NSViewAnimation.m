// SPDX-License-Identifier: MIT
#import <AppKit/NSViewAnimation.h>
#import <AppKit/NSView.h>
#import <Foundation/NSString.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSValue.h>
#import <Foundation/NSMapTable.h>

@interface NSAnimation (NSViewAnimationPrivateProgress)
- (void)_setProgressHandler:(void (^)(float, BOOL, BOOL))handler;
- (void)_setSendProgressAllTheTime:(signed char)send;
@end

@interface NSViewAnimation ()
- (void)_applyProgress:(float)progress;
@end

NSString * const NSViewAnimationTargetKey = @"NSViewAnimationTargetKey";
NSString * const NSViewAnimationStartFrameKey = @"NSViewAnimationStartFrameKey";
NSString * const NSViewAnimationEndFrameKey = @"NSViewAnimationEndFrameKey";
NSString * const NSViewAnimationEffectKey = @"NSViewAnimationEffectKey";
NSString * const NSViewAnimationFadeInEffect = @"NSViewAnimationFadeInEffect";
NSString * const NSViewAnimationFadeOutEffect = @"NSViewAnimationFadeOutEffect";

@interface NSViewAnimationInfo : NSObject
@property (nonatomic, strong) NSView *view;
@property (nonatomic) NSRect startFrame;
@property (nonatomic) NSRect endFrame;
@property (nonatomic) double startAlpha;
@property (nonatomic) double endAlpha;
@property (nonatomic) double originalAlpha;
@property (nonatomic) BOOL fade;
@property (nonatomic) BOOL originalHidden;
@end
@implementation NSViewAnimationInfo
@end

@implementation NSViewAnimation

- (void)_applyProgress:(float)progress
{
    double amount = self.currentValue;
    for (NSViewAnimationInfo *info in _viewAnimationInfo.objectEnumerator) {
        NSView *view = info.view;
        if (view == nil)
            continue;
        NSRect a = info.startFrame, b = info.endFrame;
        NSRect frame = NSMakeRect(a.origin.x + (b.origin.x - a.origin.x) * amount,
                                  a.origin.y + (b.origin.y - a.origin.y) * amount,
                                  a.size.width + (b.size.width - a.size.width) * amount,
                                  a.size.height + (b.size.height - a.size.height) * amount);
        [view setFrame:frame];
        if (info.fade)
            view.alphaValue = info.startAlpha + (info.endAlpha - info.startAlpha) * amount;
        if (info.fade && progress >= 1.0f && info.endAlpha == 0.0)
            view.hidden = YES;
    }
}

- (instancetype)init
{
    return [self initWithViewAnimations:@[]];
}

- (instancetype)initWithViewAnimations:(NSArray *)animations
{
    if ((self = [super init])) {
        __weak NSViewAnimation *weakSelf = self;
        _viewAnimations = [animations copy] ?: @[];
        _viewAnimationInfo = [NSMapTable strongToStrongObjectsMapTable];
        _windowAnimationInfo = [NSMapTable weakToStrongObjectsMapTable];
        self.animationBlockingMode = NSAnimationNonblocking;
        [self _setSendProgressAllTheTime:1];
        [self _setProgressHandler:^(float progress, BOOL didStop, BOOL didFinish) {
            (void)didStop;
            (void)didFinish;
            [weakSelf _applyProgress:progress];
        }];
    }
    return self;
}

- (NSArray *)viewAnimations
{
    return _viewAnimations ?: @[];
}

- (void)setViewAnimations:(NSArray *)animations
{
    if (self.isAnimating)
        [self stopAnimation];
    _viewAnimations = [animations copy] ?: @[];
    [_viewAnimationInfo removeAllObjects];
}

- (void)_setupAnimationInfo
{
    [_viewAnimationInfo removeAllObjects];
    for (NSDictionary *entry in self.viewAnimations) {
        if (![entry respondsToSelector:@selector(objectForKey:)])
            continue;
        id target = entry[NSViewAnimationTargetKey];
        if (![target isKindOfClass:[NSView class]])
            continue;
        NSView *view = target;
        NSViewAnimationInfo *info = [[NSViewAnimationInfo alloc] init];
        info.view = view;
        info.startFrame = view.frame;
        info.endFrame = view.frame;
        NSValue *startFrame = entry[NSViewAnimationStartFrameKey];
        NSValue *endFrame = entry[NSViewAnimationEndFrameKey];
        if ([startFrame respondsToSelector:@selector(rectValue)])
            info.startFrame = startFrame.rectValue;
        if ([endFrame respondsToSelector:@selector(rectValue)])
            info.endFrame = endFrame.rectValue;
        NSString *effect = entry[NSViewAnimationEffectKey];
        info.fade = [effect isEqual:NSViewAnimationFadeInEffect] ||
                    [effect isEqual:NSViewAnimationFadeOutEffect];
        info.originalHidden = view.hidden;
        info.originalAlpha = view.alphaValue;
        info.startAlpha = [effect isEqual:NSViewAnimationFadeInEffect] ? 0.0 : view.alphaValue;
        info.endAlpha = [effect isEqual:NSViewAnimationFadeOutEffect] ? 0.0 : view.alphaValue;
        if ([effect isEqual:NSViewAnimationFadeInEffect])
            view.hidden = NO;
        [_viewAnimationInfo setObject:info forKey:view];
    }
}

- (void)startAnimation
{
    [self _setupAnimationInfo];
    [super startAnimation];
    if (self.isAnimating)
        [self setCurrentProgress:0.0f];
}

- (void)setCurrentProgress:(float)progress
{
    [super setCurrentProgress:progress];
    [self _applyProgress:progress];
}

- (void)stopAnimation
{
    [super stopAnimation];
    for (NSViewAnimationInfo *info in _viewAnimationInfo.objectEnumerator) {
        if (info.view != nil && info.fade) {
            info.view.alphaValue = info.originalAlpha;
            info.view.hidden = info.originalHidden;
        }
    }
}

- (void)blockingProgress
{
    NSAnimationBlockingMode previous = self.animationBlockingMode;
    self.animationBlockingMode = NSAnimationBlocking;
    [self startAnimation];
    self.animationBlockingMode = previous;
}

@end
