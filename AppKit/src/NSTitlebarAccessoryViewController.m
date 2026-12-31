// SPDX-License-Identifier: MIT
#import <AppKit/NSTitlebarAccessoryViewController.h>
#import <objc/runtime.h>

static char PearsTitlebarAccessoryAnimationKey;

@implementation NSTitlebarAccessoryViewController

- (NSLayoutAttribute)layoutAttribute { return (NSLayoutAttribute)_layoutAttribute; }
- (void)setLayoutAttribute:(NSLayoutAttribute)value
{
    if (_layoutAttribute == value)
        return;
    _layoutAttribute = value;
    [self.view setNeedsLayout:YES];
}
- (double)fullScreenMinHeight { return _fullScreenMinHeight; }
- (void)setFullScreenMinHeight:(double)value
{
    if (value < 0.0)
        value = 0.0;
    _fullScreenMinHeight = value;
}
- (BOOL)isHidden { return _hidden != 0; }
- (void)setHidden:(BOOL)value
{
    _hidden = value != NO;
    self.view.hidden = _hidden;
}
- (void)viewWillAppear
{
    [super viewWillAppear];
    _visibleAmount = _hidden ? 0.0 : 1.0;
}
- (void)viewDidAppear
{
    [super viewDidAppear];
    _visibleAmount = _hidden ? 0.0 : 1.0;
}
- (void)viewWillDisappear
{
    [super viewWillDisappear];
    _visibleAmount = 0.0;
}
- (void)viewDidDisappear
{
    [super viewDidDisappear];
    _visibleAmount = 0.0;
}
- (double)visibleAmount { return _visibleAmount; }
- (double)revealAmount { return _revealAmount; }
- (void)setRevealAmount:(double)value
{
    _revealAmount = value < 0.0 ? 0.0 : (value > 1.0 ? 1.0 : value);
    _visibleAmount = _hidden ? 0.0 : _revealAmount;
}
- (id)containingClipView { return _containingClipView; }
- (id)separatorView { return _separatorView; }
- (void)setInFullScreen:(signed char)value { _inFullScreen = value != 0; }
- (signed char)inFullScreen { return _inFullScreen; }
- (void)setIsToolbarAccessoryView:(signed char)value { _isToolbarAccessoryView = value != 0; }
- (signed char)isToolbarAccessoryView { return _isToolbarAccessoryView; }
- (void)setAutomaticallyAdjustsSize:(signed char)value { _automaticallyAdjustsSize = value != 0; }
- (signed char)automaticallyAdjustsSize { return _automaticallyAdjustsSize; }
- (void)setAllowsAutomaticSeparator:(signed char)value { _allowsAutomaticSeparator = value != 0; }
- (signed char)allowsAutomaticSeparator { return _allowsAutomaticSeparator; }
- (id)preferredScrollEdgeEffectStyle { return _preferredScrollEdgeEffectStyle; }
- (void)setPreferredScrollEdgeEffectStyle:(id)value { _preferredScrollEdgeEffectStyle = value; }
- (id)animationData { return objc_getAssociatedObject(self, &PearsTitlebarAccessoryAnimationKey); }
- (void)setAnimationData:(id)value
{
    objc_setAssociatedObject(self, &PearsTitlebarAccessoryAnimationKey, value,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
@end
