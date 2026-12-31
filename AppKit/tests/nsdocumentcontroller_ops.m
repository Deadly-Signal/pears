// SPDX-License-Identifier: MIT
// Cross-link document-controller type, open, duplicate, recent, and validation paths.
#import <AppKit/NSDocumentController.h>
#import <AppKit/NSDocument.h>
#import <AppKit/NSMenu.h>
#import <AppKit/NSMenuItem.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSData.h>
#import <Foundation/NSError.h>
#import <Foundation/NSFileManager.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>
#import <Foundation/NSURL.h>
#import <Foundation/NSUserDefaults.h>

@interface OpsDocument : NSDocument
@property (nonatomic, copy) NSData *contents;
@property (nonatomic) BOOL failRead;
@end

@implementation OpsDocument
+ (NSArray *)readableTypes { return @[@"public.plain-text"]; }
+ (NSArray *)writableTypes { return @[@"public.plain-text"]; }
+ (NSArray *)fileExtensionsFromType:(NSString *)type
{
    return [type isEqualToString:@"public.plain-text"] ? @[@"opsdoc"] : @[];
}
- (instancetype)initWithType:(NSString *)type error:(NSError **)error
{
    (void)type;
    (void)error;
    return [super init];
}
- (BOOL)readFromURL:(NSURL *)url ofType:(NSString *)type error:(NSError **)error
{
    (void)type;
    if (self.failRead) {
        if (error != NULL)
            *error = [NSError errorWithDomain:@"OpsDocument" code:1 userInfo:@{}];
        return NO;
    }
    self.contents = [NSData dataWithContentsOfURL:url];
    if (self.contents != nil)
        return YES;
    if (error != NULL)
        *error = nil;
    return NO;
}
- (NSDocument *)duplicate
{
    OpsDocument *copy = [[OpsDocument alloc] init];
    copy.contents = self.contents;
    copy.failRead = self.failRead;
    return copy;
}
@end

@interface OpsController : NSDocumentController
@end
@implementation OpsController
- (NSArray *)documentClassNames { return @[@"OpsDocument"]; }
@end

@interface OpsCloseCallback : NSObject
@property (nonatomic) BOOL called;
@property (nonatomic) BOOL closed;
- (void)controller:(NSDocumentController *)controller closed:(BOOL)closed
       contextInfo:(void *)contextInfo;
@end

@implementation OpsCloseCallback
- (void)controller:(NSDocumentController *)controller closed:(BOOL)closed
       contextInfo:(void *)contextInfo
{
    (void)controller;
    (void)contextInfo;
    self.called = YES;
    self.closed = closed;
}
@end

int main(void)
{
    int result = 0;
    NSDocumentController *controller = [[OpsController alloc] init];
    NSString *directory = [NSTemporaryDirectory() stringByAppendingPathComponent:
        @"document-controller-ops"];
    NSError *error = nil;
    NSURL *url = nil;
    NSURL *missingURL = nil;
    NSData *payload = nil;
    OpsDocument *opened = nil;
    NSDocument *copy = nil;
    NSDocument *secondCopy = nil;
    NSMenu *menu = nil;
    NSMenuItem *clearItem = nil;
    NSMenuItem *saveItem = nil;
    NSMenuItem *newItem = nil;
    NSDocumentController *restored = nil;
    OpsDocument *failingSource = nil;
    NSDocument *untitled = nil;
    OpsCloseCallback *closeCallback = nil;
    if (![[NSFileManager defaultManager] createDirectoryAtPath:directory
        withIntermediateDirectories:YES attributes:@{} error:&error]) {
        result = 1;
        goto cleanup;
    }
    url = [NSURL fileURLWithPath:
        [directory stringByAppendingPathComponent:@"source.opsdoc"]];
    payload = [@"controller fixture" dataUsingEncoding:NSUTF8StringEncoding];
    if (![payload writeToURL:url atomically:YES]) {
        result = 2;
        goto cleanup;
    }
    if (![[controller typeFromFileExtension:@"OPSdoc"] isEqualToString:
            @"public.plain-text"] ||
        [controller documentClassForType:@"public.plain-text"] != [OpsDocument class] ||
        ![[controller fileExtensionsFromType:@"public.plain-text"] containsObject:@"opsdoc"] ||
        ![[controller displayNameForType:@"public.plain-text"] isEqualToString:@"public.plain-text"]) {
        result = 3;
        goto cleanup;
    }
    untitled = [controller makeUntitledDocumentOfType:@"public.plain-text"
        error:&error];
    if (untitled == nil || untitled.fileURL != nil) {
        result = 20;
        goto cleanup;
    }
    [untitled close];
    opened = (OpsDocument *)[controller
        openDocumentWithContentsOfURL:url display:NO error:&error];
    if (opened == nil || ![opened.contents isEqual:payload] ||
        [controller documentForURL:url] != opened) {
        result = 4;
        goto cleanup;
    }
    saveItem = [[NSMenuItem alloc] initWithTitle:@"Save"
        action:@selector(saveDocument:) keyEquivalent:@""];
    newItem = [[NSMenuItem alloc] initWithTitle:@"New"
        action:@selector(newDocument:) keyEquivalent:@""];
    if (![controller validateUserInterfaceItem:saveItem] ||
        ![controller validateMenuItem:newItem]) {
        result = 18;
        goto cleanup;
    }
    copy = [controller duplicateDocumentWithContentsOfURL:url
        copying:YES displayName:@"Copy" error:&error];
    if (copy == nil || copy == opened || ![copy.displayName isEqualToString:@"Copy"] ||
        copy.fileURL != nil) {
        result = 5;
        goto cleanup;
    }
    secondCopy = [controller duplicateDocumentWithContentsOfURL:url
        copying:YES displayName:@"Copy" error:&error];
    if (secondCopy == nil || ![secondCopy.displayName isEqualToString:@"Copy 2"]) {
        result = 6;
        goto cleanup;
    }
    [controller noteNewRecentDocumentURL:url];
    [controller noteNewRecentDocumentURL:url];
    menu = [[NSMenu alloc] initWithTitle:@"Recent"];
    [controller populateOpenRecentMenu:menu];
    if (controller.recentDocumentURLs.count != 1 || menu.numberOfItems != 1 ||
        [[menu itemAtIndex:0] representedObject] == nil) {
        result = 7;
        goto cleanup;
    }
    clearItem = [[NSMenuItem alloc] initWithTitle:@"Clear"
        action:@selector(clearRecentDocuments:) keyEquivalent:@""];
    if (![controller validateMenuItem:clearItem]) {
        result = 8;
        goto cleanup;
    }
    [controller clearRecentDocuments:nil];
    if ([controller validateMenuItem:clearItem]) {
        result = 9;
        goto cleanup;
    }
    if (![controller closeAllDocuments] || controller.documents.count != 0) {
        result = 10;
        goto cleanup;
    }
    if ([controller validateMenuItem:saveItem]) {
        result = 19;
        goto cleanup;
    }
    missingURL = [NSURL fileURLWithPath:
        [directory stringByAppendingPathComponent:@"missing.opsdoc"]];
    if ([controller openDocumentWithContentsOfURL:missingURL display:NO
        error:&error] != nil || error == nil || controller.documents.count != 0) {
        result = 11;
        goto cleanup;
    }
    error = nil;
    if ([controller typeForContentsOfURL:
            [NSURL URLWithString:@"https://example.invalid/file.opsdoc"]
            error:&error] != nil || error == nil) {
        result = 12;
        goto cleanup;
    }
    error = nil;
    if ([controller typeForContentsOfURL:missingURL error:&error] != nil ||
        error == nil) {
        result = 13;
        goto cleanup;
    }
    [[NSUserDefaults standardUserDefaults] setObject:@[
        @17, @"relative.opsdoc", @"https://example.invalid/bad",
        url.path, url.path
    ] forKey:@"NSRecentDocumentURLs"];
    restored = [[OpsController alloc] init];
    if (restored.recentDocumentURLs.count != 1 ||
        ![restored.recentDocumentURLs[0] isEqual:url]) {
        result = 14;
        goto cleanup;
    }
    [controller clearRecentDocuments:nil];
    if ([controller typeFromFileExtension:@"unknown-controller-extension"] != nil) {
        result = 15;
        goto cleanup;
    }
    failingSource = [[OpsDocument alloc] init];
    failingSource.fileURL = url;
    failingSource.failRead = YES;
    [controller removeDocument:opened];
    [controller addDocument:failingSource];
    error = nil;
    if ([controller duplicateDocumentWithContentsOfURL:url copying:YES
        displayName:nil error:&error] != nil || error == nil) {
        result = 16;
        goto cleanup;
    }
    [controller removeDocument:failingSource];
    closeCallback = [[OpsCloseCallback alloc] init];
    [controller closeAllDocumentsWithDelegate:closeCallback
        didCloseAllSelector:@selector(controller:closed:contextInfo:)
        contextInfo:NULL];
    if (controller.documents.count != 0 || !closeCallback.called ||
        !closeCallback.closed) {
        result = 17;
        goto cleanup;
    }
cleanup:
    [controller clearRecentDocuments:nil];
    [[NSFileManager defaultManager] removeItemAtPath:directory error:NULL];
    return result;
}
