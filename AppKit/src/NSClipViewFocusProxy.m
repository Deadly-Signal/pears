// SPDX-License-Identifier: MIT
#import <AppKit/NSClipView.h>
#import <AppKit/NSClipViewFocusProxy.h>
#import <AppKit/NSView.h>
#import <Foundation/NSValue.h>
#import <objc/runtime.h>
#include <math.h>

static char NSClipViewFocusProxyOffsetKey;

@implementation NSClipViewFocusProxy
- (instancetype)init { return [self initWithView:nil]; }
- (instancetype)initWithView:(NSClipView *)view { return [super initWithView:view]; }
- (NSClipView *)clipView { return (NSClipView *)self.view; }
- (NSPoint)contentOffset
{
    NSClipView *view = self.clipView;
    if (view != nil && [view respondsToSelector:@selector(bounds)]) return view.bounds.origin;
    NSValue *value = objc_getAssociatedObject(self, &NSClipViewFocusProxyOffsetKey);
    return value == nil ? NSZeroPoint : value.pointValue;
}
- (void)setContentOffset:(NSPoint)offset
{
    if (!isfinite(offset.x) || !isfinite(offset.y)) return;
    NSClipView *view = self.clipView;
    if (view != nil) {
        NSSize content = self.contentSize, visible = self.visibleSize;
        double maxX = content.width > visible.width ? content.width - visible.width : 0.0;
        double maxY = content.height > visible.height ? content.height - visible.height : 0.0;
        offset.x = fmax(0.0, fmin(offset.x, maxX));
        offset.y = fmax(0.0, fmin(offset.y, maxY));
    }
    objc_setAssociatedObject(self, &NSClipViewFocusProxyOffsetKey, [NSValue valueWithPoint:offset], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (view != nil && [view respondsToSelector:@selector(scrollToPoint:)]) [view scrollToPoint:offset];
}
- (NSSize)contentSize
{
    NSClipView *view = self.clipView;
    if (view != nil && [view respondsToSelector:@selector(documentView)]) {
        NSView *document = (NSView *)view.documentView;
        if (document != nil && [document respondsToSelector:@selector(bounds)]) return document.bounds.size;
    }
    return NSZeroSize;
}
- (NSSize)visibleSize { NSClipView *view = self.clipView; return view == nil ? NSZeroSize : view.bounds.size; }
- (id)coordinateSpace { return self.clipView; }
- (double)_pageScrollDistance:(unsigned long long)distance
{
    double extent = (distance & 1U) != 0 ? self.visibleSize.width : self.visibleSize.height;
    return extent > 0.0 ? extent : 0.0;
}
- (signed char)scrollHeading:(unsigned long long)heading
{
    (void)heading;
    // TODO: Map private heading values after their Tahoe encoding is measured.
    return 1;
}
- (NSPoint)targetScrollOffset:(unsigned long long)offset
{
    NSPoint point = self.contentOffset;
    double amount = [self _pageScrollDistance:offset];
    if ((offset & 1U) != 0) point.x += amount;
    else point.y += amount;
    NSSize content = self.contentSize, visible = self.visibleSize;
    double maxX = content.width > visible.width ? content.width - visible.width : 0.0;
    double maxY = content.height > visible.height ? content.height - visible.height : 0.0;
    point.x = fmax(0.0, fmin(point.x, maxX));
    point.y = fmax(0.0, fmin(point.y, maxY));
    return point;
}
@end
