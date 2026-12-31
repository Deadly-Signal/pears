// SPDX-License-Identifier: MIT
#import <AppKit/NSStatusBarButton.h>
#import <AppKit/NSStatusItem.h>
#import <AppKit/NSStatusBar.h>
#import <AppKit/NSMenu.h>
#import <AppKit/NSImage.h>
#import <AppKit/NSApplication.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>
#import <Foundation/NSAttributedString.h>
#import <Foundation/NSValue.h>
#import <objc/message.h>
#import <objc/runtime.h>

static char PearsStatusBarButtonItemKey;
static char PearsStatusBarButtonBarKey;
static char PearsStatusBarButtonAppearsDisabledKey;
static char PearsStatusBarButtonDoubleActionKey;
static char PearsStatusBarButtonStatusMenuKey;
static char PearsStatusBarButtonAlternateImageKey;

@interface NSStatusItem (PearsStatusBarButton)
- (void)performClick:(id)sender;
@end

@implementation NSStatusBarButton
- (instancetype)initWithFrame:(NSRect)frame inStatusBar:(NSStatusBar *)statusBar
{
    self = [super initWithFrame:frame];
    if (self != nil) {
        objc_setAssociatedObject(self, &PearsStatusBarButtonBarKey, statusBar,
                                 OBJC_ASSOCIATION_ASSIGN);
        self.bordered = NO;
        self.title = @"";
        [super setTarget:self];
        [super setAction:@selector(pearsActivateStatusItem:)];
    }
    return self;
}

- (void)pearsBindStatusItem:(NSStatusItem *)item
{
    objc_setAssociatedObject(self, &PearsStatusBarButtonItemKey, item,
                             OBJC_ASSOCIATION_ASSIGN);
    if (item != nil && item.alternateImage != nil)
        self.alternateImage = item.alternateImage;
    if (item != nil && self.statusMenu != item.menu)
        self.statusMenu = item.menu;
}

- (id)_statusItem
{
    return objc_getAssociatedObject(self, &PearsStatusBarButtonItemKey);
}

// Keep the public status-item title and the button's actual cell content in
// sync regardless of which side is mutated. NSStatusItem also forwards title
// changes to its button; the equality check makes that two-way path terminate.
- (void)setTitle:(NSString *)title
{
    NSString *normalizedTitle = title ?: @"";
    [super setTitle:normalizedTitle];

    NSStatusItem *item = objc_getAssociatedObject(self, &PearsStatusBarButtonItemKey);
    if (item != nil && ![item.title isEqualToString:normalizedTitle])
        item.title = normalizedTitle;
}

- (void)setAttributedTitle:(NSAttributedString *)title
{
    [super setAttributedTitle:title];

    NSStatusItem *item = objc_getAssociatedObject(self, &PearsStatusBarButtonItemKey);
    NSString *plainTitle = title.string ?: @"";
    if (item != nil && ![item.title isEqualToString:plainTitle])
        item.title = plainTitle;
}

// Tahoe's NSStatusBarButton setter updates NSButton's image first. Its
// status-item synchronization is conditional on the active cell not being the
// specialized status-bar cell; this implementation mirrors that behavior.
- (void)setImage:(NSImage *)image
{
    [super setImage:image];
    NSStatusItem *item = objc_getAssociatedObject(self, &PearsStatusBarButtonItemKey);
    if (item != nil)
        item.image = image;
}

- (NSImage *)alternateImage
{
    return objc_getAssociatedObject(self, &PearsStatusBarButtonAlternateImageKey);
}

- (void)setAlternateImage:(NSImage *)image
{
    objc_setAssociatedObject(self, &PearsStatusBarButtonAlternateImageKey, image,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsDisplay:YES];
    NSStatusItem *item = objc_getAssociatedObject(self, &PearsStatusBarButtonItemKey);
    if (item != nil)
        item.alternateImage = image;
}

- (void)pearsActivateStatusItem:(id)sender
{
    NSStatusItem *item = objc_getAssociatedObject(self, &PearsStatusBarButtonItemKey);
    if (item == nil || !item.isVisible || !item.isEnabled)
        return;
    NSMenu *menu = self.statusMenu;
    if (menu != nil) {
        [item popUpStatusItemMenu:menu];
        return;
    }
    [item performClick:sender ?: self];
}

- (SEL)doubleAction
{
    return (SEL)[objc_getAssociatedObject(self, &PearsStatusBarButtonDoubleActionKey)
        pointerValue];
}

- (void)setDoubleAction:(SEL)action
{
    NSValue *wrapped = action == NULL ? nil : [NSValue valueWithPointer:action];
    objc_setAssociatedObject(self, &PearsStatusBarButtonDoubleActionKey, wrapped,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (NSMenu *)statusMenu
{
    return objc_getAssociatedObject(self, &PearsStatusBarButtonStatusMenuKey);
}

// The public `menu` surface mirrors the status-menu association so bound
// status-item menus can be assigned through either spelling.
- (NSMenu *)menu { return self.statusMenu; }
- (void)setMenu:(NSMenu *)menu { self.statusMenu = menu; }

- (void)setStatusMenu:(NSMenu *)menu
{
    if (self.statusMenu == menu)
        return;
    objc_setAssociatedObject(self, &PearsStatusBarButtonStatusMenuKey, menu,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    NSStatusItem *item = objc_getAssociatedObject(self, &PearsStatusBarButtonItemKey);
    if (item != nil && item.menu != menu)
        item.menu = menu;
    [self setNeedsDisplay:YES];
}

- (signed char)appearsDisabled
{
    return [objc_getAssociatedObject(self, &PearsStatusBarButtonAppearsDisabledKey) boolValue];
}

- (void)setAppearsDisabled:(signed char)value
{
    BOOL disabled = value != 0;
    if (self.appearsDisabled == disabled)
        return;
    objc_setAssociatedObject(self, &PearsStatusBarButtonAppearsDisabledKey, @(value != 0),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    self.enabled = !disabled;
    [self setNeedsDisplay:YES];
}

- (void)rightMouseDown:(NSEvent *)event
{
    NSStatusItem *item = objc_getAssociatedObject(self, &PearsStatusBarButtonItemKey);
    if (item == nil || !item.isVisible || !item.isEnabled)
        return;
    NSMenu *menu = self.statusMenu;
    if (menu != nil) {
        [item popUpStatusItemMenu:menu];
        return;
    }
    [super rightMouseDown:event];
}

- (void)mouseDown:(NSEvent *)event
{
    [super mouseDown:event];
    if (event.clickCount < 2)
        return;

    NSStatusItem *item = objc_getAssociatedObject(self, &PearsStatusBarButtonItemKey);
    SEL action = item.doubleAction;
    if (item == nil || action == NULL || !item.isEnabled || !item.isVisible)
        return;

    id target = item.target;
    if (target != nil && [target respondsToSelector:action]) {
        ((void (*)(id, SEL, id))objc_msgSend)(target, action, self);
        return;
    }
    NSApplication *application = [NSApplication sharedApplication];
    if ([application respondsToSelector:@selector(sendAction:to:from:)])
        (void)[application sendAction:action to:nil from:self];
}

// NSStatusItem owns its target/action state. Keep the button's action routed
// through its owner so installing a status-item menu cannot bypass the menu.
- (void)setTarget:(id)target { (void)target; }
- (id)target { return self; }
- (void)setAction:(SEL)action { (void)action; }
- (SEL)action { return @selector(pearsActivateStatusItem:); }
@end
