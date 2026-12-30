// SPDX-License-Identifier: MIT
#import <AppKit/NSBackgroundExtensionView.h>
#import <Foundation/NSGeometry.h>

@implementation NSBackgroundExtensionView

- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    if (self) {
        observationToken.object = nil;
        observationToken.reserved[0] = NULL;
        observationToken.reserved[1] = NULL;
        observationToken.reserved[2] = NULL;
        _disableBlurEffects = 0;
        automaticallyPlacesContentView = 1;
        effectsView = nil;
    }
    return self;
}

- (signed char)disableBlurEffects { return _disableBlurEffects; }
- (void)setDisableBlurEffects:(signed char)effects
{
    if (_disableBlurEffects == effects)
        return;
    _disableBlurEffects = effects;
    // TODO: Rebuild the background effects view without the blur pass.
    [self setNeedsDisplay:YES];
}

- (signed char)automaticallyPlacesContentView
{
    return automaticallyPlacesContentView;
}
- (void)setAutomaticallyPlacesContentView:(signed char)places
{
    if (automaticallyPlacesContentView == places)
        return;
    automaticallyPlacesContentView = places;
    // TODO: Recompute the content placement inset when automatic placement
    // is enabled.
    [self setNeedsLayout:YES];
}

- (signed char)disableAutomaticLayout
{
    // Tahoe exposes this as the inverse of automaticallyPlacesContentView.
    return automaticallyPlacesContentView ? 0 : 1;
}
- (void)setDisableAutomaticLayout:(signed char)layout
{
    [self setAutomaticallyPlacesContentView:layout ? 0 : 1];
}

- (id)observationToken { return observationToken.object; }
- (void)setObservationToken:(id)token
{
    if (observationToken.object == token)
        return;
    // TODO: Retain the observation token under the target memory model and
    // rewire the KVO observation it represents.
    observationToken.object = token;
}

- (NSView *)contentView { return contentView; }
- (void)setContentView:(NSView *)view
{
    if (contentView == view)
        return;
    [contentView removeFromSuperview];
    contentView = view;
    if (view != nil) {
        if (view.superview != self)
            [self addSubview:view];
    }
    // TODO: Rebuild the background effects view for the new content.
    [self updateEffectsView];
}

- (void)updateEffectsView
{
    // TODO: Create the private effects view backing the extended background
    // once the WindowServer background-extension surface is available. The
    // Tahoe layout records it at 0x248 (`effectsView`).
}

- (void)observeValueForKeyPath:(NSString *)keyPath
                      ofObject:(id)object
                        change:(NSDictionary *)change
                       context:(void *)context
{
    (void)keyPath;
    (void)object;
    (void)change;
    (void)context;
    // The observation token drives Tahoe's background-extension updates;
    // without token semantics, observations are no-ops here.
}

- (void)layout
{
    [super layout];
    if (contentView != nil) {
        NSRect bounds = self.bounds;
        NSSize size = bounds.size;
        if (automaticallyPlacesContentView) {
            NSSize intrinsicSize = [contentView intrinsicContentSize];
            if (intrinsicSize.width > 0.0 && intrinsicSize.height > 0.0) {
                size.width = intrinsicSize.width < bounds.size.width
                                 ? intrinsicSize.width : bounds.size.width;
                size.height = intrinsicSize.height < bounds.size.height
                                  ? intrinsicSize.height : bounds.size.height;
            }
        }
        contentView.frame = NSMakeRect(
            bounds.origin.x + (bounds.size.width - size.width) / 2.0,
            bounds.origin.y + (bounds.size.height - size.height) / 2.0,
            size.width, size.height);
    }
    // TODO: Apply the background extension beyond the frame edges when the
    // clipping surface supports it.
}

@end
