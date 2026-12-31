// SPDX-License-Identifier: MIT
#import <AppKit/NSTouchBar.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>
static char PBPickerLabels, PBPickerImages, PBPickerMode, PBPickerSelection, PBPickerTarget, PBPickerAction, PBPickerEnabled, PBPickerCollapsedTitle, PBPickerCollapsedImage, PBPickerColor, PBPickerRepresentation;
@implementation NSPickerTouchBarItem
+ (instancetype)pickerTouchBarItemWithIdentifier:(NSString *)identifier labels:(NSArray *)labels selectionMode:(NSInteger)mode target:(id)target action:(SEL)action {
    NSPickerTouchBarItem *item = [[self alloc] initWithIdentifier:identifier]; item.numberOfOptions = (NSInteger)[labels count]; objc_setAssociatedObject(item, &PBPickerLabels, [labels mutableCopy], OBJC_ASSOCIATION_RETAIN_NONATOMIC); item.selectionMode = mode; item.target = target; item.action = action; return item;
}
+ (instancetype)pickerTouchBarItemWithIdentifier:(NSString *)identifier images:(NSArray *)images selectionMode:(NSInteger)mode target:(id)target action:(SEL)action {
    NSPickerTouchBarItem *item = [[self alloc] initWithIdentifier:identifier]; item.numberOfOptions = (NSInteger)[images count]; objc_setAssociatedObject(item, &PBPickerImages, [images mutableCopy], OBJC_ASSOCIATION_RETAIN_NONATOMIC); item.selectionMode = mode; item.target = target; item.action = action; return item;
}
- (NSInteger)numberOfOptions { return [objc_getAssociatedObject(self, &PBPickerLabels) count] ?: [objc_getAssociatedObject(self, &PBPickerImages) count]; }
- (void)setNumberOfOptions:(NSInteger)n { if (n < 0) n = 0; NSMutableArray *a = [NSMutableArray arrayWithCapacity:(NSUInteger)n]; for (NSInteger i=0;i<n;i++) [a addObject:@""]; objc_setAssociatedObject(self, &PBPickerLabels, a, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (NSInteger)selectedIndex { return [objc_getAssociatedObject(self, &PBPickerSelection) integerValue]; }
- (void)setSelectedIndex:(NSInteger)n { if (n >= 0 && n < self.numberOfOptions) objc_setAssociatedObject(self, &PBPickerSelection, @(n), OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (NSInteger)selectionMode { return [objc_getAssociatedObject(self, &PBPickerMode) integerValue]; }
- (void)setSelectionMode:(NSInteger)v { objc_setAssociatedObject(self, &PBPickerMode, @(v), OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (NSInteger)controlRepresentation { return [objc_getAssociatedObject(self, &PBPickerRepresentation) integerValue]; }
- (void)setControlRepresentation:(NSInteger)v { objc_setAssociatedObject(self, &PBPickerRepresentation, @(v), OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (id)target { return objc_getAssociatedObject(self, &PBPickerTarget); }
- (void)setTarget:(id)v { objc_setAssociatedObject(self, &PBPickerTarget, v, OBJC_ASSOCIATION_ASSIGN); }
- (SEL)action { return NSSelectorFromString(objc_getAssociatedObject(self, &PBPickerAction)); }
- (void)setAction:(SEL)v { objc_setAssociatedObject(self, &PBPickerAction, v ? NSStringFromSelector(v) : nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (BOOL)isEnabled { id v = objc_getAssociatedObject(self, &PBPickerEnabled); return v == nil || [v boolValue]; }
- (void)setEnabled:(BOOL)v { objc_setAssociatedObject(self, &PBPickerEnabled, @(v), OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (NSString *)labelAtIndex:(NSInteger)i { NSArray *a = objc_getAssociatedObject(self, &PBPickerLabels); return i >= 0 && (NSUInteger)i < [a count] ? [a objectAtIndex:(NSUInteger)i] : nil; }
- (NSImage *)imageAtIndex:(NSInteger)i { NSArray *a = objc_getAssociatedObject(self, &PBPickerImages); return i >= 0 && (NSUInteger)i < [a count] ? [a objectAtIndex:(NSUInteger)i] : nil; }
- (void)setLabel:(NSString *)v atIndex:(NSInteger)i { NSMutableArray *a = objc_getAssociatedObject(self, &PBPickerLabels); if (i >= 0 && (NSUInteger)i < [a count]) [a replaceObjectAtIndex:(NSUInteger)i withObject:v ?: @""]; }
- (void)setImage:(NSImage *)v atIndex:(NSInteger)i { NSMutableArray *a = objc_getAssociatedObject(self, &PBPickerImages); if (v != nil && i >= 0 && (NSUInteger)i < [a count]) [a replaceObjectAtIndex:(NSUInteger)i withObject:v]; }
- (NSString *)collapsedRepresentationLabel { return objc_getAssociatedObject(self, &PBPickerCollapsedTitle); }
- (void)setCollapsedRepresentationLabel:(NSString *)v { objc_setAssociatedObject(self, &PBPickerCollapsedTitle, [v copy], OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (NSImage *)collapsedRepresentationImage { return objc_getAssociatedObject(self, &PBPickerCollapsedImage); }
- (void)setCollapsedRepresentationImage:(NSImage *)v { objc_setAssociatedObject(self, &PBPickerCollapsedImage, v, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (NSColor *)selectionColor { return objc_getAssociatedObject(self, &PBPickerColor); }
- (void)setSelectionColor:(NSColor *)v { objc_setAssociatedObject(self, &PBPickerColor, v, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (NSString *)customizationLabel { return objc_getAssociatedObject(self, @selector(customizationLabel)) ?: self.identifier; }
- (void)setCustomizationLabel:(NSString *)v { objc_setAssociatedObject(self, @selector(customizationLabel), [v copy], OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
@end
