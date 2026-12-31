// SPDX-License-Identifier: MIT
#import <AppKit/NSSharingService.h>
#import <AppKit/NSSharingServicePicker.h>
#import <AppKit/NSSharingServicePickerToolbarItem.h>
#import <AppKit/NSMenu.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>

@interface SharingFixtureDelegate : NSObject <NSSharingServiceDelegate, NSSharingServicePickerDelegate>
@property(nonatomic) NSUInteger performed;
@property(nonatomic) NSUInteger chosen;
@end

@implementation SharingFixtureDelegate
- (void)sharingService:(NSSharingService *)service didShareItems:(NSArray *)items
{
    (void)service;
    if (items.count != 0) self.performed++;
}
- (NSArray *)sharingServicePicker:(NSSharingServicePicker *)picker
    sharingServicesForItems:(NSArray *)items proposedSharingServices:(NSArray *)services
{
    (void)picker; (void)items;
    return services;
}
- (void)sharingServicePicker:(NSSharingServicePicker *)picker
    didChooseSharingService:(NSSharingService *)service
{
    (void)picker; (void)service;
    self.chosen++;
}
@end

int main(void)
{
    __block NSUInteger handlerCalls = 0;
    NSSharingService *service = [[NSSharingService alloc]
        initWithName:@"fixture.share" title:@"Fixture" image:nil alternateImage:nil
        type:0 handler:^(NSArray *items) { if (items.count == 1) handlerCalls++; }];
    SharingFixtureDelegate *delegate = [[SharingFixtureDelegate alloc] init];
    service.delegate = delegate;
    service.subject = @"Subject";
    service.recipients = @[@"person@example.invalid"];
    NSArray *items = @[@"payload"];
    if (![service canPerformWithItems:items] || ![service.subject isEqual:@"Subject"] ||
        service.recipients.count != 1)
        return 1;
    [service performWithItems:items];
    if (handlerCalls != 1 || delegate.performed != 1)
        return 2;

    NSSharingServicePicker *picker = [[NSSharingServicePicker alloc] initWithItems:items];
    picker.applicationServices = @[service];
    picker.delegate = delegate;
    __block id menu = nil;
    [picker getMenuWithCompletion:^(id result) { menu = result; }];
    if (![menu isKindOfClass:[NSMenu class]] || [(NSMenu *)menu numberOfItems] == 0)
        return 3;
    NSSharingServicePickerToolbarItem *toolbar =
        [[NSSharingServicePickerToolbarItem alloc] initWithItemIdentifier:@"share"];
    toolbar.picker = picker;
    if (toolbar.picker != picker || ![toolbar isKindOfClass:[NSSharingServicePickerToolbarItem class]])
        return 4;
    [picker close];
    return 0;
}
