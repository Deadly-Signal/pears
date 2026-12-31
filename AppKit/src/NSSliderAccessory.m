// SPDX-License-Identifier: MIT
#import <AppKit/NSSliderAccessory.h>
#import <AppKit/NSSliderAccessoryBehavior.h>
#import <AppKit/NSImage.h>
#import <AppKit/NSSlider.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>

static char PearsSliderAccessoryViewKey;
static char PearsSliderAccessorySliderKey;
static char PearsSliderAccessoryLabelKey;

@interface PearsSliderAccessoryWeakReference : NSObject
@property (nonatomic, weak) id object;
@end
@implementation PearsSliderAccessoryWeakReference
@end

@implementation NSSliderAccessory

+ (instancetype)accessoryWithImage:(NSImage *)image
{
    return [[self alloc] initWithImage:image];
}

- (instancetype)init
{
    self = [super init];
    if (self != nil) {
        _enabled = 1;
        _behavior = [NSSliderAccessoryBehavior automaticBehavior];
    }
    return self;
}

- (instancetype)initWithImage:(NSImage *)image
{
    self = [self init];
    if (self != nil)
        _content = image;
    return self;
}

- (id)container { return _container; }
- (void)setContainer:(id)container { _container = container; }
- (NSSlider *)enclosingSlider
{
    return ((PearsSliderAccessoryWeakReference *)
        objc_getAssociatedObject(self, &PearsSliderAccessorySliderKey)).object;
}
- (void)setEnclosingSlider:(NSSlider *)slider
{
    PearsSliderAccessoryWeakReference *reference =
        objc_getAssociatedObject(self, &PearsSliderAccessorySliderKey);
    if (reference == nil) {
        reference = [[PearsSliderAccessoryWeakReference alloc] init];
        objc_setAssociatedObject(self, &PearsSliderAccessorySliderKey, reference,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    reference.object = slider;
}
- (NSSliderAccessoryBehavior *)behavior { return _behavior; }
- (void)setBehavior:(NSSliderAccessoryBehavior *)behavior
{
    if (_behavior != behavior)
        _behavior = [behavior copy];
}
- (signed char)isEnabled { return _enabled; }
- (void)setEnabled:(signed char)enabled { _enabled = enabled != 0; }
- (signed char)repeatsOnLongPress
{
    return [_behavior repeatsOnLongPressForAccessory:self];
}
- (NSImage *)_image { return [_content isKindOfClass:[NSImage class]] ? _content : nil; }
- (NSView *)view
{
    id view = objc_getAssociatedObject(self, &PearsSliderAccessoryViewKey);
    return [view isKindOfClass:[NSView class]] ? view : nil;
}
- (void)setView:(NSView *)view
{
    objc_setAssociatedObject(self, &PearsSliderAccessoryViewKey, view,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (NSSize)preferredSize
{
    NSView *view = self.view;
    if (view != nil)
        return view.intrinsicContentSize;
    NSImage *image = self._image;
    return image != nil ? image.size : NSMakeSize(0.0, 0.0);
}
- (NSSize)intrinsicContentSize { return self.preferredSize; }
- (void)drawWithFrame:(NSRect)frame
{
    if (!self.isEnabled)
        return;
    NSView *view = self.view;
    if (view != nil) {
        [view drawRect:frame];
        return;
    }
    NSImage *image = self._image;
    if (image != nil)
        [image drawInRect:frame fromRect:NSZeroRect
                operation:NSCompositeSourceOver fraction:1.0];
}
- (void)drawRect:(NSRect)frame { [self drawWithFrame:frame]; }
- (BOOL)isAccessibilityElement { return YES; }
- (BOOL)accessibilityPerformPress
{
    if (!self.isEnabled)
        return NO;
    [self.behavior performActionForAccessory:self];
    return YES;
}
- (id)accessibilityLabel
{
    id label = objc_getAssociatedObject(self, &PearsSliderAccessoryLabelKey);
    if (label != nil)
        return label;
    return self._image.accessibilityDescription;
}
- (id)accessibilityValue { return @(self.isEnabled); }
- (NSRect)accessibilityFrame { return self.view.frame; }
- (void)encodeWithCoder:(id)coder
{
    [coder encodeObject:_content forKey:@"content"];
    [coder encodeObject:_behavior forKey:@"behavior"];
    [coder encodeBool:self.isEnabled forKey:@"enabled"];
}
- (instancetype)initWithCoder:(id)coder
{
    self = [self init];
    if (self != nil) {
        _content = [coder decodeObjectForKey:@"content"];
        NSSliderAccessoryBehavior *behavior = [coder decodeObjectForKey:@"behavior"];
        if (behavior != nil)
            self.behavior = behavior;
        self.enabled = [coder decodeBoolForKey:@"enabled"];
    }
    return self;
}
@end
