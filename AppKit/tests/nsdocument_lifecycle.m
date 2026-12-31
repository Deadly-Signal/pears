// SPDX-License-Identifier: MIT
// Cross-link fixture for document persistence and lifecycle behavior.
#import <AppKit/NSDocument.h>
#import <AppKit/NSWindowController.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSData.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSFileWrapper.h>
#import <Foundation/NSFileManager.h>
#import <Foundation/NSError.h>
#import <Foundation/NSString.h>
#import <Foundation/NSURL.h>
#import <Foundation/NSUUID.h>
#import <objc/message.h>
#include <sys/stat.h>

@interface LifecycleDocument : NSDocument
@property (copy) NSData *payload;
@end

@implementation LifecycleDocument
+ (NSArray *)readableTypes { return @[ @"fixture" ]; }
+ (NSArray *)writableTypes { return @[ @"fixture" ]; }
+ (BOOL)autosavesInPlace { return YES; }
- (NSData *)dataOfType:(NSString *)typeName error:(NSError **)error
{
    (void)typeName;
    if (error != NULL)
        *error = nil;
    return self.payload;
}
- (BOOL)readFromData:(NSData *)data ofType:(NSString *)typeName error:(NSError **)error
{
    (void)typeName;
    self.payload = data;
    if (error != NULL)
        *error = nil;
    return YES;
}
@end

@interface ElsewhereLifecycleDocument : LifecycleDocument
@end

@implementation ElsewhereLifecycleDocument
+ (BOOL)autosavesInPlace { return NO; }
@end

@interface WrapperLifecycleDocument : NSDocument
@property (copy) NSData *payload;
@property BOOL failWrites;
@end

@interface FailingFileWrapper : NSFileWrapper
@end

@implementation FailingFileWrapper
- (BOOL)writeToURL:(NSURL *)url options:(NSUInteger)options
    originalContentsURL:(NSURL *)originalContentsURL error:(NSError **)error
{
    (void)url;
    (void)options;
    (void)originalContentsURL;
    if (error != NULL)
        *error = [NSError errorWithDomain:@"LifecycleFixture" code:1 userInfo:@{}];
    return NO;
}
@end

@implementation WrapperLifecycleDocument
+ (NSArray *)readableTypes { return @[ @"package" ]; }
+ (NSArray *)writableTypes { return @[ @"package" ]; }
- (NSData *)dataOfType:(NSString *)typeName error:(NSError **)error
{
    (void)typeName;
    if (error != NULL)
        *error = nil;
    return nil;
}
- (NSFileWrapper *)fileWrapperOfType:(NSString *)typeName error:(NSError **)error
{
    (void)typeName;
    if (self.failWrites)
        return [[FailingFileWrapper alloc] init];
    NSFileWrapper *child = [[NSFileWrapper alloc]
        initRegularFileWithContents:self.payload];
    child.preferredFilename = @"payload";
    NSFileWrapper *directory = [[NSFileWrapper alloc]
        initDirectoryWithFileWrappers:@{ @"payload": child }];
    if (error != NULL)
        *error = nil;
    return directory;
}
- (BOOL)readFromFileWrapper:(NSFileWrapper *)wrapper ofType:(NSString *)typeName
    error:(NSError **)error
{
    (void)typeName;
    self.payload = ((NSFileWrapper *)wrapper.fileWrappers[@"payload"]).regularFileContents;
    if (error != NULL)
        *error = nil;
    return self.payload != nil;
}
@end

@interface CloseReviewProbe : NSObject
- (void)review:(NSDocument *)document shouldClose:(BOOL)shouldClose
    contextInfo:(void *)contextInfo;
@end

@implementation CloseReviewProbe
- (void)review:(NSDocument *)document shouldClose:(BOOL)shouldClose
    contextInfo:(void *)contextInfo
{
    (void)document;
    *(BOOL *)contextInfo = shouldClose;
}
@end

int main(void)
{
    NSString *directory = [NSTemporaryDirectory() stringByAppendingPathComponent:
        [NSString stringWithFormat:@"nsdocument-%@", NSUUID.UUID.UUIDString]];
    NSError *error = nil;
    NSFileManager *manager = [NSFileManager defaultManager];
    if (![manager createDirectoryAtPath:directory withIntermediateDirectories:YES
        attributes:@{} error:&error])
        return 1;
    NSURL *url = [NSURL fileURLWithPath:[directory stringByAppendingPathComponent:@"file.fixture"]];
    NSData *first = [@"first" dataUsingEncoding:NSUTF8StringEncoding];
    NSData *second = [@"second" dataUsingEncoding:NSUTF8StringEncoding];
    LifecycleDocument *document = [[LifecycleDocument alloc] initWithType:@"fixture" error:&error];
    if (document == nil)
        return 2;
    document.payload = first;
    [document updateChangeCount:NSChangeDone];
    if (!document.isDocumentEdited ||
        ![document saveToURL:url ofType:@"fixture" forSaveOperation:NSSaveAsOperation error:&error])
        return 3;
    if (document.isDocumentEdited || ![document.fileURL isEqual:url])
        return 4;
    document.payload = second;
    [document updateChangeCount:NSChangeDone];
    if (![document revertToContentsOfURL:url ofType:@"fixture" error:&error] ||
        ![document.payload isEqual:first] || document.isDocumentEdited)
        return 5;
    [document updateChangeCount:NSChangeDone];
    __block BOOL autosaveSucceeded = NO;
    [document autosaveWithImplicitCancellability:YES completionHandler:^(BOOL saved, NSError *saveError) {
        (void)saveError;
        autosaveSucceeded = saved;
    }];
    if (!autosaveSucceeded)
        return 6;
    if ([document writableTypesForSaveOperation:NSSaveOperation].count != 1)
        return 7;
    if ([document saveToURL:url ofType:@"not-writable"
        forSaveOperation:NSSaveAsOperation error:&error] || error == nil)
        return 8;
    NSWindowController *controller = [[NSWindowController alloc] initWithWindow:nil];
    [document addWindowController:controller];
    [document addWindowController:controller];
    if (document.windowControllers.count != 1 || controller.document != document)
        return 9;
    CloseReviewProbe *probe = [[CloseReviewProbe alloc] init];
    BOOL shouldClose = NO;
    SEL reviewSelector = sel_registerName(
        "canCloseDocumentWithDelegate:shouldCloseSelector:contextInfo:");
    ((void (*)(id, SEL, id, SEL, void *))objc_msgSend)(document, reviewSelector,
        probe, @selector(review:shouldClose:contextInfo:), &shouldClose);
    if (!shouldClose)
        return 10;
    [document close];
    if (document.windowControllers.count != 0 || controller.document != nil)
        return 11;
    if ([document saveToURL:url ofType:@"fixture" forSaveOperation:NSSaveOperation error:&error])
        return 12;

    NSString *packagePath = [directory stringByAppendingPathComponent:@"fixture.package"];
    NSURL *packageURL = [NSURL fileURLWithPath:packagePath];
    WrapperLifecycleDocument *package = [[WrapperLifecycleDocument alloc]
        initWithType:@"package" error:&error];
    package.payload = first;
    if (![package saveToURL:packageURL ofType:@"package"
            forSaveOperation:NSSaveAsOperation error:&error])
        return 13;
    package.payload = second;
    package.failWrites = YES;
    if ([package saveToURL:packageURL ofType:@"package"
            forSaveOperation:NSSaveOperation error:&error])
        return 14;
    NSData *originalPackageData = [NSData dataWithContentsOfURL:
        [NSURL fileURLWithPath:[packagePath stringByAppendingPathComponent:@"payload"]]
        options:0 error:&error];
    if (![originalPackageData isEqual:first])
        return 15;
    package.failWrites = NO;
    if (chmod(packagePath.fileSystemRepresentation, 0640) != 0)
        return 16;
    [package updateChangeCount:NSChangeDone];
    if (![package saveToURL:packageURL ofType:@"package"
            forSaveOperation:NSSaveOperation error:&error])
        return 17;
    if (![package revertToContentsOfURL:packageURL ofType:@"package" error:&error] ||
        ![package.payload isEqual:second])
        return 18;
    struct stat packageInfo;
    if (stat(packagePath.fileSystemRepresentation, &packageInfo) != 0 ||
        (packageInfo.st_mode & 0777) != 0640)
        return 19;
    NSData *packageData = [NSData dataWithContentsOfURL:
        [NSURL fileURLWithPath:[packagePath stringByAppendingPathComponent:@"payload"]]
        options:0 error:&error];
    if (![packageData isEqual:second])
        return 20;

    ElsewhereLifecycleDocument *elsewhere = [[ElsewhereLifecycleDocument alloc] init];
    elsewhere.payload = second;
    [elsewhere updateChangeCount:NSChangeDone];
    __block BOOL elsewhereSucceeded = NO;
    [elsewhere autosaveWithImplicitCancellability:YES
        completionHandler:^(BOOL saved, NSError *saveError) {
            (void)saveError;
            elsewhereSucceeded = saved;
        }];
    NSURL *autosaveURL = ((id (*)(id, SEL))objc_msgSend)(elsewhere,
        sel_registerName("autosavedContentsFileURL"));
    if (!elsewhereSucceeded || elsewhere.fileURL != nil ||
        !elsewhere.isDocumentEdited || autosaveURL == nil)
        return 21;
    if (![[NSFileManager defaultManager] fileExistsAtPath:
            autosaveURL.path])
        return 22;
    if (![manager removeItemAtURL:autosaveURL error:&error])
        return 23;
    [elsewhere close];
    if (![manager removeItemAtPath:directory error:&error])
        return 24;
    return 0;
}
