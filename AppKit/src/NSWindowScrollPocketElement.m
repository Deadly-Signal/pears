// SPDX-License-Identifier: MIT
#import <AppKit/NSWindowScrollPocketElement.h>

@implementation NSWindowScrollPocketElement
- (instancetype)initWithWindow:(NSWindow *)window frame:(NSRect)frame style:(long long)style cornerRadii:(NSViewCornerRadii *)radii
{
    self = [super init];
    if (self != nil) {
        _window = window;
        _frame = frame;
        _style = style;
        _cornerRadii = radii;
    }
    return self;
}
- (void *)identifier { return _identifier; }
- (void)setIdentifier:(void *)identifier { _identifier = identifier; }
- (NSWindow *)window { return _window; }
- (void)setWindow:(NSWindow *)window { _window = window; }
- (NSRect)frame { return _frame; }
- (void)setFrame:(NSRect)frame { _frame = frame; }
- (long long)style { return _style; }
- (void)setStyle:(long long)style { _style = style; }
- (NSViewCornerRadii *)cornerRadii { return _cornerRadii; }
- (void)setCornerRadii:(NSViewCornerRadii *)radii { _cornerRadii = radii; }
@end
