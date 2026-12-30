// SPDX-License-Identifier: MIT
#import <AppKit/NSColorPanel.h>
#import <Foundation/NSNumber.h>
#import <objc/message.h>
#import <objc/runtime.h>

// TODO: Implement the picker views, color-space switching, persistence, and
// visual presentation. This bounded implementation models shared state only.
static NSColorPanel *NSColorPanelShared;
static NSInteger NSColorPanelDefaultMode;
static unsigned long NSColorPanelDefaultPickerMask;
static char NSColorPanelColorKey;
static char NSColorPanelModeKey;

@implementation NSColorPanel

+ (NSColorPanel *)sharedColorPanel
{
    if (NSColorPanelShared == nil)
        NSColorPanelShared = [[self alloc] init];
    return NSColorPanelShared;
}

+ (BOOL)sharedColorPanelExists
{
    return NSColorPanelShared != nil;
}

+ (void)setPickerMode:(NSInteger)mode
{
    NSColorPanelDefaultMode = mode;
    if (NSColorPanelShared != nil)
        NSColorPanelShared.mode = mode;
}

+ (void)setPickerMask:(unsigned long)mask
{
    NSColorPanelDefaultPickerMask = mask;
    (void)NSColorPanelDefaultPickerMask; // Picker selection UI is incomplete.
}

- (instancetype)init
{
    self = [super init];
    if (self != nil) {
        [self setColor:[NSColor blackColor]];
        self.mode = NSColorPanelDefaultMode;
        _showsAlpha = 1;
        _continuous = 1;
    }
    return self;
}

- (NSColor *)color
{
    return objc_getAssociatedObject(self, &NSColorPanelColorKey);
}
- (void)setColor:(NSColor *)color
{
    if (color == nil)
        return;
    NSColor *previous = self.color;
    if (previous != nil &&
        previous.redComponent == color.redComponent &&
        previous.greenComponent == color.greenComponent &&
        previous.blueComponent == color.blueComponent &&
        previous.alphaComponent == color.alphaComponent)
        return;

    objc_setAssociatedObject(self, &NSColorPanelColorKey, [color copy],
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    id target = _target;
    SEL action = _action;
    if (target != nil && action != NULL) {
        void (*sendAction)(id, SEL, id) = (void (*)(id, SEL, id))objc_msgSend;
        sendAction(target, action, self);
    }
}
- (NSInteger)mode
{
    id value = objc_getAssociatedObject(self, &NSColorPanelModeKey);
    return value == nil ? NSColorPanelDefaultMode : [value integerValue];
}
- (void)setMode:(NSInteger)mode
{
    objc_setAssociatedObject(self, &NSColorPanelModeKey, @(mode),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (BOOL)showsAlpha { return _showsAlpha != 0; }
- (void)setShowsAlpha:(BOOL)value { _showsAlpha = value != NO; }
- (BOOL)isContinuous { return _continuous != 0; }
- (void)setContinuous:(BOOL)value { _continuous = value != NO; }
- (double)alpha { return self.color.alphaComponent; }
- (id)target { return _target; }
- (void)setTarget:(id)target { _target = target; }
- (SEL)action { return _action; }
- (void)setAction:(SEL)action { _action = action; }
- (id)accessoryView { return _accessoryView; }
- (void)setAccessoryView:(id)view { _accessoryView = view; }

@end
