// SPDX-License-Identifier: MIT
#import <AppKit/NSMenuServicesView.h>
#import <AppKit/NSFont.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSString.h>
#import <math.h>

@implementation _NSMenuServicesView
@synthesize bundlePath = _bundlePath, categoryName = _categoryName, explicitMenuItem = _explicitMenuItem;
- (BOOL)shouldDrawCategoryName { return _flags._shouldDrawCategoryName != 0; }
- (void)setShouldDrawCategoryName:(BOOL)v { _flags._shouldDrawCategoryName = v ? 1U : 0U; [self setNeedsDisplay:YES]; }
- (BOOL)shouldDrawCategoryArea { return _flags._shouldDrawCategoryArea != 0; }
- (void)setShouldDrawCategoryArea:(BOOL)v { _flags._shouldDrawCategoryArea = v ? 1U : 0U; [self setNeedsDisplay:YES]; }
- (BOOL)isSpacer { return _flags._isSpacer != 0; }
- (void)setIsSpacer:(BOOL)v { _flags._isSpacer = v ? 1U : 0U; }
- (BOOL)isEditServicesItem { return _flags._isEditServicesItem != 0; }
- (void)setIsEditServicesItem:(BOOL)v { _flags._isEditServicesItem = v ? 1U : 0U; }
- (BOOL)isNoServicesApplyItem { return _flags._isNoServiceApplyItem != 0; }
- (void)setIsNoServicesApplyItem:(BOOL)v { _flags._isNoServiceApplyItem = v ? 1U : 0U; }
- (BOOL)iconIsDefaultBrowser { return _flags._iconIsDefaultBrowser != 0; }
- (void)setIconIsDefaultBrowser:(BOOL)v { _flags._iconIsDefaultBrowser = v ? 1U : 0U; }
- (NSString *)title { return self.explicitMenuItem.title ?: @""; }
- (NSMenuItem *)representingMenuItem { return self.explicitMenuItem; }
- (BOOL)isFlipped { return YES; }
- (NSSize)intrinsicContentSize { return self.frame.size; }
- (void)sizeToFit {
    [self computeMinimumWidthsIfNecessary];
    CGFloat width = _minimumWidths[0] + _minimumWidths[1] + _minimumWidths[2];
    [self setFrameSize:NSMakeSize(MAX(width, self.frame.size.width), self.frame.size.height)];
}
- (void)computeMinimumWidthsIfNecessary {
    _minimumWidths[0] = 18.0;
    _minimumWidths[1] = self.categoryName.length ?
        (double)self.categoryName.length * 7.0 : 0.0;
    _minimumWidths[2] = (double)self.title.length * 7.0;
}
- (void)getMinimumWidths:(double *)widths {
    if (widths == NULL) return;
    [self computeMinimumWidthsIfNecessary];
    for (NSUInteger i = 0; i < 3; i++) widths[i] = _minimumWidths[i];
}
- (void)setActualWidths:(const double *)widths {
    if (widths == NULL) return;
    for (NSUInteger i = 0; i < 3; i++) {
        double width = widths[i];
        _actualWidths[i] = isfinite(width) && width > 0.0 ? width : 0.0;
    }
}
- (void)loadedImage:(NSImage *)image { _image = image; _flags._imageIsLoaded = 1; [self setNeedsDisplay:YES]; }
- (void)drawRect:(NSRect)rect { (void)rect; }
// TODO: Render Services row typography, icons, and selection material when
// the Services row renderer and material drawing APIs are available.
@end
