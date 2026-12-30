// SPDX-License-Identifier: MIT
#import <AppKit/NSGlassEffectContainerView.h>
#import <Foundation/NSGeometry.h>

@implementation NSGlassEffectContainerView

- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    if (self) {
        _smoothness = 0.0;
    }
    return self;
}

- (double)spacing { return _smoothness; }
- (void)setSpacing:(double)spacing
{
    if (_smoothness == spacing)
        return;
    // Negative spacing is clamped to zero; spacing drives how smoothly the
    // glass materials of member views blend across shared regions.
    _smoothness = spacing > 0.0 ? spacing : 0.0;
    // TODO: Rebuild the container's shared effects view with the new
    // smoothness and update member constraints.
    [self setNeedsDisplay:YES];
}

- (NSView *)contentView { return _contentView; }
- (void)setContentView:(NSView *)view
{
    if (_contentView == view)
        return;
    [_contentView removeFromSuperview];
    _contentView = view;
    if (view != nil) {
        view.frame = NSMakeRect(0, 0, self.bounds.size.width,
                                self.bounds.size.height);
        if (view.superview != self)
            [self addSubview:view];
        // TODO: Install the Tahoe content-view constraints instead of frame
        // pinning once the layout constraint surface exists.
    }
}

- (unsigned long long)_vibrantBlendingStyleForSubtree
{
    // Tahoe reads the blending style from the vibrancy system; the local
    // surface reports the container's resolved subtree style.
    return 0;
}
- (void)_setVibrantBlendingStyleForSubtree:(unsigned long long)subtree
{
    // TODO: Propagate the subtree blending style to member effect views.
    (void)subtree;
}

- (void)layout
{
    [super layout];
    if (_contentView != nil) {
        NSRect bounds = self.bounds;
        _contentView.frame = NSMakeRect(0, 0, bounds.size.width,
                                        bounds.size.height);
    }
    // TODO: Refresh the shared effects view and member view constraints.
}

- (void)_windowChangedKeyState
{
    [super _windowChangedKeyState];
    // TODO: Refresh member glass states from the window's key state.
    [self setNeedsDisplay:YES];
}

@end
