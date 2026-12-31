// SPDX-License-Identifier: MIT
// Focused Dock-menu and Services requestor eligibility checks.
#import <AppKit/NSApplication.h>
#import <AppKit/NSMenu.h>
#import <Foundation/NSString.h>

@interface NSApplication (ServicesBatch)
- (void)setDelegate:(id)delegate;
- (NSMenu *)applicationDockMenu:(NSApplication *)sender;
- (void)setDockMenu:(NSMenu *)menu;
- (void)setServicesProvider:(id)provider;
- (void)registerServicesMenuSendTypes:(NSArray *)sendTypes returnTypes:(NSArray *)returnTypes;
- (id)validRequestorForSendType:(NSString *)sendType returnType:(NSString *)returnType;
@end

@interface ServicesBatchProvider : NSObject
- (void)readSelectionFromPasteboard:(id)pasteboard;
- (void)writeSelectionToPasteboard:(id)pasteboard;
@end
@implementation ServicesBatchProvider
- (void)readSelectionFromPasteboard:(id)pasteboard { (void)pasteboard; }
- (void)writeSelectionToPasteboard:(id)pasteboard { (void)pasteboard; }
@end

@interface ServicesBatchDelegate : NSObject
@property (nonatomic, strong) NSMenu *dockMenu;
- (NSMenu *)applicationDockMenu:(NSApplication *)application;
@end
@implementation ServicesBatchDelegate
- (NSMenu *)applicationDockMenu:(NSApplication *)application
{
    (void)application;
    return self.dockMenu;
}
@end

int main(void)
{
    NSApplication *application = [[NSApplication alloc] init];
    NSMenu *fallbackDockMenu = [[NSMenu alloc] initWithTitle:@"Fallback"];
    NSMenu *delegateDockMenu = [[NSMenu alloc] initWithTitle:@"Delegate"];
    [application setDockMenu:fallbackDockMenu];
    if ([application applicationDockMenu:application] != fallbackDockMenu)
        return 1;

    ServicesBatchDelegate *delegate = [[ServicesBatchDelegate alloc] init];
    delegate.dockMenu = delegateDockMenu;
    [application setDelegate:delegate];
    if ([application applicationDockMenu:application] != delegateDockMenu)
        return 2;

    ServicesBatchProvider *provider = [[ServicesBatchProvider alloc] init];
    [application setServicesProvider:provider];
    [application registerServicesMenuSendTypes:@[@"public.text"]
                                    returnTypes:@[@"public.data"]];
    if ([application validRequestorForSendType:@"public.text"
                                    returnType:@"public.data"] != provider ||
        [application validRequestorForSendType:@"public.image"
                                    returnType:@"public.data"] != nil ||
        [application validRequestorForSendType:@"public.text"
                                    returnType:@"public.image"] != nil)
        return 3;

    [application registerServicesMenuSendTypes:@[] returnTypes:@[]];
    if ([application validRequestorForSendType:@"public.text" returnType:nil] != nil ||
        [application validRequestorForSendType:nil returnType:@"public.data"] != nil ||
        [application validRequestorForSendType:nil returnType:nil] != provider)
        return 4;
    [application setServicesProvider:nil];
    return [application validRequestorForSendType:nil returnType:nil] == nil ? 0 : 5;
}
