// SPDX-License-Identifier: MIT
#import <AppKit/NSFindIndicator.h>
#import <AppKit/NSTextFinder.h>
#import <AppKit/NSView.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSValue.h>
#import <objc/message.h>
#import <objc/runtime.h>

static char NSFindIndicatorDrawingKey;

@implementation NSFindIndicator

- (id)textFinder { return _textFinder; }
- (void)setTextFinder:(id)finder { _textFinder = finder; }
- (id)imageProvider { return _imageProvider; }
- (void)setImageProvider:(id)provider { _imageProvider = [provider copy]; }
- (id)parentWindow { return _parentWindow; }
- (void)setParentWindow:(id)window { _parentWindow = window; }
- (NSArray *)rects { return _rects; }
- (void)setRects:(NSArray *)rects
{
    _rects = [rects copy];
    _bounds = NSZeroRect;
    if (_rects.count != 0) {
        _bounds = [_rects[0] rectValue];
        for (NSUInteger index = 1; index < _rects.count; index++)
            _bounds = NSUnionRect(_bounds, [_rects[index] rectValue]);
    }
}
- (BOOL)isVisible { return _visible != 0; }
- (void)setVisible:(BOOL)visible
{
    _visible = visible ? 1 : 0;
    if (!visible) _animationInProgress = 0.0;
}
- (id)delegate { return _delegate; }
- (void)setDelegate:(id)delegate { _delegate = delegate; }
- (BOOL)usesThreadedAnimation { return _usesThreadedAnimation != 0; }
- (void)setUsesThreadedAnimation:(BOOL)enabled
{
    _usesThreadedAnimation = enabled ? 1 : 0;
}
- (id)view { return _view; }
- (void)setView:(id)view
{
    if (_view == view) return;
    SEL removeSelector = sel_registerName("_setFindIndicator:forView:");
    if (_view != nil && [NSTextFinder respondsToSelector:removeSelector])
        ((void (*)(id, SEL, id, id))objc_msgSend)(
            [NSTextFinder class], removeSelector, nil, _view);
    _view = view;
    if (_view != nil && [NSTextFinder respondsToSelector:removeSelector])
        ((void (*)(id, SEL, id, id))objc_msgSend)(
            [NSTextFinder class], removeSelector, self, _view);
}
- (id)contentDrawer { return _contentDrawer; }
- (void)setContentDrawer:(id)drawer { _contentDrawer = [drawer copy]; }
- (id)completionHandler { return _completionHandler; }
- (void)setCompletionHandler:(id)handler { _completionHandler = [handler copy]; }

- (void)updateWithRects:(NSArray *)rects
{
    self.rects = rects;
    self.visible = rects.count != 0;
}
- (void)pulseAndFade:(BOOL)fade
{
    _shouldFade = fade ? 1 : 0;
    _animationInProgress = 1.0;
    self.visible = YES;
}
- (void)pulseWithFade:(BOOL)fade andDissolve:(BOOL)dissolve
{
    [self pulseAndFade:fade];
    if (dissolve) [self dissolve];
}
- (void)dissolve
{
    _animationInProgress = 0.0;
    self.visible = NO;
    if (_completionHandler != nil)
        ((void (^)(void))_completionHandler)();
}
- (void)_cancel
{
    _animationInProgress = 0.0;
    self.visible = NO;
}
- (void)recognizerWillBeginAnimation:(id)animation
{
    (void)animation;
    _animationInProgress = 1.0;
    self.visible = YES;
}
- (void)recognizerDidUpdateAnimation:(id)animation
{
    if ([animation respondsToSelector:@selector(progress)])
        _animationInProgress = ((double (*)(id, SEL))objc_msgSend)(
            animation, @selector(progress));
    if (_view != nil && [_view respondsToSelector:@selector(setNeedsDisplay:)])
        ((void (*)(id, SEL, BOOL))objc_msgSend)(_view, @selector(setNeedsDisplay:), YES);
}
- (void)recognizerDidCompleteAnimation:(id)animation
{
    (void)animation;
    [self dissolve];
}
- (void)recognizerDidCancelAnimation:(id)animation
{
    (void)animation;
    [self _cancel];
}
- (void)recognizerDidDismissAnimation:(id)animation
{
    (void)animation;
    [self _cancel];
}
+ (void)beginDrawing
{
    objc_setAssociatedObject(self, &NSFindIndicatorDrawingKey, @YES,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
+ (void)endDrawing
{
    objc_setAssociatedObject(self, &NSFindIndicatorDrawingKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
+ (BOOL)isDrawing
{
    return [objc_getAssociatedObject(self, &NSFindIndicatorDrawingKey) boolValue];
}
@end
