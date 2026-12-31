// SPDX-License-Identifier: MIT
#import <AppKit/NSSharingServicePickerToolbarItem.h>
#import <AppKit/NSSharingService.h>
#import <objc/message.h>

@implementation NSSharingServicePickerToolbarItem
- (instancetype)initWithItemIdentifier:(NSString *)identifier
{
    self = [super initWithItemIdentifier:identifier];
    if (self != nil) {
        self.label = @"Share";
        self.paletteLabel = @"Share";
        self.target = self;
        self.action = @selector(share:);
    }
    return self;
}
- (NSSharingServicePicker *)picker { return _picker; }
- (void)setPicker:(NSSharingServicePicker *)value { _picker = value; _picker.delegate = self; }
- (NSSharingServicePicker *)collapsedPicker { return _collapsedPicker; }
- (void)setCollapsedPicker:(NSSharingServicePicker *)value { _collapsedPicker = value; _collapsedPicker.delegate = self; }
- (signed char)isShowing { return _isShowing; }
- (void)setIsShowing:(signed char)value { _isShowing = value != 0; }
- (id)delegate { return _delegate; }
- (void)setDelegate:(id)value { _delegate = value; }
- (void)share:(id)sender
{
    (void)sender;
    NSSharingServicePicker *picker = _picker ?: _collapsedPicker;
    if (picker == nil)
        return;
    _isShowing = 1;
    [picker showRelativeToRect:NSZeroRect ofView:self.view preferredEdge:0];
}
- (void)sharingServicePicker:(NSSharingServicePicker *)picker didChooseSharingService:(NSSharingService *)service
{
    (void)picker;
    id delegate = _delegate;
    SEL callback = @selector(sharingServicePickerToolbarItem:didChooseSharingService:);
    if ([delegate respondsToSelector:callback])
        ((void (*)(id, SEL, id, id))objc_msgSend)(delegate, callback, self, service);
}
- (NSArray *)sharingServicePicker:(NSSharingServicePicker *)picker sharingServicesForItems:(NSArray *)items proposedSharingServices:(NSArray *)services
{
    (void)picker; (void)items; (void)services;
    return services;
}
- (id)sharingServicePicker:(NSSharingServicePicker *)picker delegateForSharingService:(NSSharingService *)service
{
    (void)picker; (void)service;
    return self;
}
- (id)sharingService:(NSSharingService *)service sourceWindowForShareItems:(NSArray *)items sharingContentScope:(long long *)scope
{
    (void)service; (void)items; (void)scope;
    return nil;
}
- (void)validate { [super validate]; self.enabled = _picker != nil || _collapsedPicker != nil; }
@end
