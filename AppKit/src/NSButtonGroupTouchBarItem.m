// SPDX-License-Identifier: MIT
#import <AppKit/NSTouchBar.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>
static char PBButtonGroupViews, PBButtonGroupSpacing;
@interface NSButtonGroupTouchBarItem ()
- (NSMutableArray *)_groupViews;
@end
@implementation NSButtonGroupTouchBarItem
- (NSMutableArray *)_groupViews {
    NSMutableArray *views = objc_getAssociatedObject(self, &PBButtonGroupViews);
    if (views == nil) { views = [[NSMutableArray alloc] init]; objc_setAssociatedObject(self, &PBButtonGroupViews, views, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
    return views;
}
- (NSInteger)viewCount { return (NSInteger)[self._groupViews count]; }
- (void)addView:(NSView *)view { [self insertView:view atIndex:self.viewCount]; }
- (void)insertView:(NSView *)view atIndex:(NSInteger)index {
    if (view == nil) return;
    NSMutableArray *views = self._groupViews;
    if (index < 0 || (NSUInteger)index > [views count]) index = (NSInteger)[views count];
    [views insertObject:view atIndex:(NSUInteger)index];
    if (self.view != nil) [self.view addSubview:view];
}
- (void)removeView:(NSView *)view { [self._groupViews removeObjectIdenticalTo:view]; [view removeFromSuperview]; }
- (NSView *)view {
    NSView *container = [super view];
    if (container == nil) { container = [[NSView alloc] initWithFrame:NSZeroRect]; [super setView:container]; }
    for (NSView *child in self._groupViews) if (child.superview != container) [container addSubview:child];
    return container;
}
- (unsigned long long)compressionOption { return _compressionOption; }
- (void)setCompressionOption:(unsigned long long)v { _compressionOption = v; }
- (unsigned long long)defaultButtonImagePosition { return _defaultButtonImagePosition; }
- (void)setDefaultButtonImagePosition:(unsigned long long)v { _defaultButtonImagePosition = v; }
- (double)preferredButtonWidth { return _preferredButtonWidth; }
- (void)setPreferredButtonWidth:(double)v { _preferredButtonWidth = v; }
- (double)buttonSpacing { return [objc_getAssociatedObject(self, &PBButtonGroupSpacing) doubleValue]; }
- (void)setButtonSpacing:(double)v { objc_setAssociatedObject(self, &PBButtonGroupSpacing, @(v), OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
@end
