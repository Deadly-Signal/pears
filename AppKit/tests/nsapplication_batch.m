// SPDX-License-Identifier: MIT
#import <AppKit/NSApplication.h>
#import <AppKit/NSMenu.h>
#import <AppKit/NSMenuItem.h>
#import <Foundation/NSString.h>

@interface NSApplication (BatchSurface)
- (void)setMainMenu:(NSMenu *)menu;
- (void)setDockMenu:(NSMenu *)menu;
- (void)setServicesMenu:(NSMenu *)menu;
- (void)setServicesProvider:(id)provider;
- (void)registerServicesMenuSendTypes:(NSArray *)sendTypes returnTypes:(NSArray *)returnTypes;
- (id)validRequestorForSendType:(NSString *)sendType returnType:(NSString *)returnType;
@end

@interface ServiceProbe : NSObject
- (void)readSelectionFromPasteboard:(id)pasteboard;
- (void)writeSelectionToPasteboard:(id)pasteboard;
@end
@implementation ServiceProbe
- (void)readSelectionFromPasteboard:(id)pasteboard { (void)pasteboard; }
- (void)writeSelectionToPasteboard:(id)pasteboard { (void)pasteboard; }
@end

@interface UpdatingMenuProbe : NSMenu
@property (nonatomic) NSInteger updateCount;
@end
@implementation UpdatingMenuProbe
- (void)update { self.updateCount++; }
@end

int main(void)
{
    NSApplication *application = [[NSApplication alloc] init];
    NSMenu *main = [[NSMenu alloc] initWithTitle:@"Main"];
    NSMenu *dock = [[NSMenu alloc] initWithTitle:@"Dock"];
    NSMenu *services = [[NSMenu alloc] initWithTitle:@"Services"];
    UpdatingMenuProbe *windows = [[UpdatingMenuProbe alloc] initWithTitle:@"Windows"];
    [application setMainMenu:main];
    [application setDockMenu:dock];
    [application setServicesMenu:services];
    application.windowsMenu = windows;
    [application updateWindowsItem];
    if (application.mainMenu != main || application.dockMenu != dock ||
        application.servicesMenu != services || application.windowsMenu != windows ||
        windows.updateCount != 1)
        return 1;

    ServiceProbe *provider = [[ServiceProbe alloc] init];
    [application setServicesProvider:provider];
    [application registerServicesMenuSendTypes:@[@"public.text"]
                                    returnTypes:@[@"public.data"]];
    if ([application validRequestorForSendType:@"public.text" returnType:@"public.data"] !=
            provider ||
        [application validRequestorForSendType:@"public.image" returnType:@"public.data"] != nil ||
        [application validRequestorForSendType:nil returnType:nil] != provider)
        return 2;

    [application setServicesProvider:nil];
    if ([application validRequestorForSendType:@"public.text" returnType:@"public.data"] != nil)
        return 3;
    return 0;
}
