// SPDX-License-Identifier: MIT
// Cross-link lifecycle checks for document/window attachment and persistence.
#import <AppKit/NSWindowController.h>
#import <AppKit/NSPersistentDocument.h>
#import <AppKit/NSDocumentTitlebarController.h>
#import <AppKit/NSWindow.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSString.h>
#import <Foundation/NSURL.h>

@interface LifecycleDocumentProbe : NSObject
@property (nonatomic, weak) NSWindow *window;
@property (nonatomic) BOOL documentEdited;
@property (nonatomic) NSUInteger addCount;
@property (nonatomic) NSUInteger removeCount;
- (NSString *)displayName;
- (void)addWindowController:(NSWindowController *)controller;
- (void)removeWindowController:(NSWindowController *)controller;
@end

@implementation LifecycleDocumentProbe
- (NSString *)displayName { return @"Lifecycle fixture"; }
- (void)addWindowController:(NSWindowController *)controller
{
    (void)controller;
    self.addCount++;
}
- (void)removeWindowController:(NSWindowController *)controller
{
    (void)controller;
    self.removeCount++;
}
@end

@interface LifecycleTitleController : NSWindowController
@end
@implementation LifecycleTitleController
- (NSString *)windowTitleForDocumentDisplayName:(NSString *)name
{
    return [name stringByAppendingString:@" — Edited"];
}
@end

@interface LifecyclePersistentDocument : NSPersistentDocument
@end
@interface NSPersistentDocument (LifecycleMoveTesting)
- (void)moveToURL:(NSURL *)url completionHandler:(void (^)(NSError *))handler;
@end
@implementation LifecyclePersistentDocument
@end

int main(void)
{
    NSWindow *window = [[NSWindow alloc] initWithContentRect:NSZeroRect
        styleMask:0 backing:0 defer:NO];
    LifecycleTitleController *controller =
        [[LifecycleTitleController alloc] initWithWindow:window];
    LifecycleDocumentProbe *document = [LifecycleDocumentProbe new];
    document.documentEdited = YES;
    controller.document = (NSDocument *)document;
    controller.document = (NSDocument *)document;
    if (document.window != window || document.addCount != 1 ||
        !window.isDocumentEdited ||
        ![window.title isEqualToString:@"Lifecycle fixture — Edited"])
        return 1;
    controller.document = nil;
    if (document.window != nil || document.removeCount != 1 ||
        window.isDocumentEdited)
        return 2;

    controller.document = (NSDocument *)document;
    [window close];
    if (controller.windowIfLoaded != nil || document.window != nil ||
        document.removeCount != 2)
        return 3;

    NSDocumentTitlebarController *titlebar =
        [NSDocumentTitlebarController new];
    titlebar.document = (NSDocument *)document;
    titlebar.title = @"Titlebar fixture";
    titlebar.documentEdited = YES;
    if (!document.documentEdited ||
        ![titlebar.title isEqualToString:@"Titlebar fixture"])
        return 4;

    LifecyclePersistentDocument *persistent =
        [[LifecyclePersistentDocument alloc] init];
    __block NSError *error = nil;
    NSURL *url = [NSURL URLWithString:@"fixture://store"];
    if ([persistent configurePersistentStoreCoordinatorForURL:url
            ofType:@"fixture" error:&error] || error == nil)
        return 5;
    error = nil;
    [persistent moveToURL:nil completionHandler:^(NSError *moveError) {
        error = moveError;
    }];
    if (error == nil)
        return 6;
    [persistent close];
    return 0;
}
