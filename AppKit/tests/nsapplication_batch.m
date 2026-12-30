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

int main(void)
{
    NSApplication *application = [[NSApplication alloc] init];
    NSMenu *main = [[NSMenu alloc] initWithTitle:@"Main"];
    NSMenu *dock = [[NSMenu alloc] initWithTitle:@"Dock"];
    NSMenu *services = [[NSMenu alloc] initWithTitle:@"Services"];
    [application setMainMenu:main];
    [application setDockMenu:dock];
    [application setServicesMenu:services];
    if (application.mainMenu != main || application.dockMenu != dock ||
        application.servicesMenu != services)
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
