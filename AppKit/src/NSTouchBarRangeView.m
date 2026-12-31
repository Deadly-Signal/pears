// SPDX-License-Identifier: MIT
#import <AppKit/NSTouchBarRangeView.h>
#import <AppKit/NSEdgeInsets.h>
#import <AppKit/NSColor.h>
#import <math.h>

@implementation NSTouchBarRangeView
+ (NSSize)monoHandleSize { return NSMakeSize(8, 18); }
- (instancetype)initWithFrame:(NSRect)frame { if ((self = [super initWithFrame:frame])) [self setWantsLayer:YES]; return self; }
- (NSColor *)tintColor { return _tintColor; }
- (void)setTintColor:(NSColor *)value { _tintColor = value; [self setNeedsDisplay:YES]; }
- (unsigned long long)handleMask { return _handleMask; }
- (void)setHandleMask:(unsigned long long)value { _handleMask = value; [self setNeedsDisplay:YES]; }
- (NSEdgeInsets)alignmentRectInsets { return NSEdgeInsetsMake(0, 4, 0, 4); }
- (NSSize)fittedSizeForSize:(NSSize)size {
    NSSize handle = [[self class] monoHandleSize];
    if (size.height < handle.height) size.height = handle.height;
    return size;
}
- (NSSize)intrinsicContentSize { return [self fittedSizeForSize:self.bounds.size]; }
- (void)setFrameSize:(NSSize)size { [super setFrameSize:[self fittedSizeForSize:size]]; }
- (unsigned long long)handleAtPoint:(NSPoint)point {
    if (point.y < NSMinY(self.bounds) || point.y > NSMaxY(self.bounds)) return 0;
    CGFloat center = NSMidX(self.bounds);
    CGFloat half = [[self class] monoHandleSize].width / 2.0;
    if (point.x <= NSMinX(self.bounds) + half) return 1;
    if (point.x >= NSMaxX(self.bounds) - half) return 2;
    return fabs(point.x - center) <= half ? 3 : 0;
}
- (void)_hasLeftHandle:(char *)left rightHandle:(char *)right {
    if (left != NULL) *left = (_handleMask & 1) != 0;
    if (right != NULL) *right = (_handleMask & 2) != 0;
}
- (double)_minWidthForSeparateHandles { return [[self class] monoHandleSize].width * 2.0; }
- (BOOL)wantsUpdateLayer { return YES; }
- (void)updateLayer { [self setNeedsDisplay:YES]; }
- (void)drawRect:(NSRect)rect { (void)rect; if (_tintColor != nil) { [_tintColor setFill]; NSRectFill(self.bounds); } }
- (void)_commonViewSetup { [self setWantsLayer:YES]; }
- (id)_coreUIDrawOptions { return nil; }
- (void)encodeWithCoder:(NSCoder *)coder {
    [coder encodeObject:_tintColor forKey:@"tintColor"];
    [coder encodeInteger:(NSInteger)_handleMask forKey:@"handleMask"];
}
- (instancetype)initWithCoder:(NSCoder *)coder {
    if ((self = [self initWithFrame:NSZeroRect])) {
        _tintColor = [coder decodeObjectForKey:@"tintColor"];
        _handleMask = (unsigned long long)[coder decodeIntegerForKey:@"handleMask"];
    }
    return self;
}
@end
