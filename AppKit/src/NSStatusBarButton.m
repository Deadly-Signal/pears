// SPDX-License-Identifier: MIT
#import <AppKit/NSStatusBarButton.h>
#import <AppKit/NSStatusItem.h>
#import <AppKit/NSStatusBar.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>
#import <objc/message.h>
#import <objc/runtime.h>

static char PearsStatusBarButtonItemKey;
static char PearsStatusBarButtonBarKey;
static char PearsStatusBarButtonAppearsDisabledKey;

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
}

- (void)pearsActivateStatusItem:(id)sender
{
    NSStatusItem *item = objc_getAssociatedObject(self, &PearsStatusBarButtonItemKey);
    [item performClick:sender ?: self];
}

- (signed char)appearsDisabled
{
    return [objc_getAssociatedObject(self, &PearsStatusBarButtonAppearsDisabledKey) boolValue];
}

- (void)setAppearsDisabled:(signed char)value
{
    objc_setAssociatedObject(self, &PearsStatusBarButtonAppearsDisabledKey, @(value != 0),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    self.enabled = !value;
}

// NSStatusItem owns its target/action state. Keep the button's action routed
// through its owner so installing a status-item menu cannot bypass the menu.
- (void)setTarget:(id)target { (void)target; }
- (id)target { return self; }
- (void)setAction:(SEL)action { (void)action; }
- (SEL)action { return @selector(pearsActivateStatusItem:); }
@end
