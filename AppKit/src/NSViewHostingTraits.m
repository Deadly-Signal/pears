// SPDX-License-Identifier: MIT
#import <AppKit/NSViewHostingTraits.h>
#import <AppKit/NSAffineTransform.h>
@implementation NSViewHostingTraits
- (instancetype)init { if ((self = [super init])) { _hostingBounds = NSZeroRect; _displayScale = 1.0; _visible = 1; } return self; }
- (NSRect)hostingBounds { return _hostingBounds; }
- (void)setHostingBounds:(NSRect)value { _hostingBounds = value; }
- (NSAppearance *)appearance { return _appearance; }
- (void)setAppearance:(NSAppearance *)value { _appearance = value; }
- (long long)layoutDirection { return _layoutDirection; }
- (void)setLayoutDirection:(long long)value { _layoutDirection = value; }
- (NSAffineTransform *)screenTransform { return _screenTransform; }
- (void)setScreenTransform:(NSAffineTransform *)value { _screenTransform = [value copy]; }
- (double)displayScale { return _displayScale; }
- (void)setDisplayScale:(double)value { _displayScale = value > 0.0 ? value : 1.0; }
- (signed char)appearsKey { return _appearsKey; }
- (void)setAppearsKey:(signed char)value { _appearsKey = value; }
- (signed char)isFlipped { return _flipped; }
- (void)setFlipped:(signed char)value { _flipped = value; }
- (signed char)isVisible { return _visible; }
- (void)setVisible:(signed char)value { _visible = value; }
- (id)copyWithZone:(NSZone *)zone { (void)zone; NSViewHostingTraits *v = [[[self class] alloc] init]; v.hostingBounds = _hostingBounds; v.appearance = _appearance; v.layoutDirection = _layoutDirection; v.screenTransform = _screenTransform; v.displayScale = _displayScale; v.appearsKey = _appearsKey; v.flipped = _flipped; v.visible = _visible; return v; }
@end
