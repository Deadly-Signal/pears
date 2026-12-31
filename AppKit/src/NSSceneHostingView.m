// SPDX-License-Identifier: MIT
#import <AppKit/NSSceneHostingView.h>
#import <AppKit/NSSceneHostingController.h>
#import <Foundation/NSArray.h>
#import <objc/runtime.h>

static char PearsSceneHostingViewObserversKey;
static char PearsSceneHostingViewUnorderedChildrenKey;
static char PearsSceneHostingViewHorizontalChildrenKey;

@implementation NSSceneHostingView
- (id)initWithFrame:(NSRect)frame {
    if ((self = [super initWithFrame:frame])) {
        useEventMask = NO;
        overrideScreenPoint = NSZeroPoint;
    }
    return self;
}
- (id)initWithCoder:(NSCoder *)coder {
    (void)coder;
    return [self initWithFrame:NSZeroRect];
}
- (id)initWithScene:(id)value {
    if ((self = [self initWithFrame:NSZeroRect])) scene = value;
    return self;
}
- (id)scene { return scene; }
- (id)layerHost { return layerHost; }
- (signed char)useEventMask { return useEventMask; }
- (void)setUseEventMask:(signed char)value { useEventMask = value; }
- (NSPoint)overrideScreenPoint { return overrideScreenPoint; }
- (void)setOverrideScreenPoint:(NSPoint)value { overrideScreenPoint = value; }
- (NSSceneHostingController *)controller { return objc_getAssociatedObject(self, @selector(controller)); }
- (void)setController:(NSSceneHostingController *)value {
    objc_setAssociatedObject(self, @selector(controller), value, OBJC_ASSOCIATION_ASSIGN);
}
- (NSArray *)windowObservers { return objc_getAssociatedObject(self, &PearsSceneHostingViewObserversKey); }
- (void)setWindowObservers:(NSArray *)value {
    objc_setAssociatedObject(self, &PearsSceneHostingViewObserversKey, [value copy], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (NSLayoutConstraint *)widthConstraint { return widthConstraint; }
- (void)setWidthConstraint:(NSLayoutConstraint *)value { widthConstraint = value; }
- (NSLayoutConstraint *)heightConstraint { return heightConstraint; }
- (void)setHeightConstraint:(NSLayoutConstraint *)value { heightConstraint = value; }
- (NSArray *)accessibilityUnorderedChildren {
    return objc_getAssociatedObject(self, &PearsSceneHostingViewUnorderedChildrenKey);
}
- (void)setAccessibilityUnorderedChildren:(NSArray *)value {
    objc_setAssociatedObject(self, &PearsSceneHostingViewUnorderedChildrenKey, [value copy], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (NSArray *)accessibilityHorizontalOrderedChildren {
    return objc_getAssociatedObject(self, &PearsSceneHostingViewHorizontalChildrenKey);
}
- (void)setAccessibilityHorizontalOrderedChildren:(NSArray *)value {
    objc_setAssociatedObject(self, &PearsSceneHostingViewHorizontalChildrenKey, [value copy], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (NSArray *)accessibilityChildren { return self.accessibilityUnorderedChildren ?: @[]; }
- (id)accessibilityChildrenAttribute { return self.accessibilityChildren; }
- (NSArray *)accessibilityChildrenInNavigationOrder {
    return self.accessibilityHorizontalOrderedChildren ?: self.accessibilityChildren;
}
- (id)accessibilityChildrenInNavigationOrderAttribute { return self.accessibilityChildrenInNavigationOrder; }
- (void)activate {
    if ([scene respondsToSelector:@selector(activate)])
        [scene performSelector:@selector(activate)];
    else if ([self.controller respondsToSelector:@selector(activate)])
        [self.controller activate];
}
- (void)sceneDidInvalidate:(id)value withContext:(id)context {
    (void)context;
    if (value == nil || value == scene)
        scene = nil;
}
- (void)scene:(id)value didUpdateClientSettings:(id)settings {
    (void)value;
    (void)settings;
    [self setNeedsDisplay:YES];
}
- (void)viewDidMoveToWindow { [super viewDidMoveToWindow]; }
- (void)viewWillMoveToWindow:(NSWindow *)window { [super viewWillMoveToWindow:window]; }
- (void)viewDidChangeEffectiveAppearance { [super viewDidChangeEffectiveAppearance]; }
- (void)geometryInWindowDidChange { }
@end
