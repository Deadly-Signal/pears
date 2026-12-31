// SPDX-License-Identifier: MIT
// Exercise save/open panel navigation, filtering, validation, and presentation.
#import <AppKit/NSSavePanel.h>
#import <AppKit/NSOpenPanel.h>
#import <Foundation/NSFileManager.h>
#import <Foundation/NSProcessInfo.h>
#import <Foundation/NSURL.h>
#import <assert.h>

@interface NativePanelDelegate : NSObject <NSOpenSavePanelDelegate>
@property BOOL accepts;
@property NSUInteger validations;
@end

@implementation NativePanelDelegate
- (BOOL)panel:(NSSavePanel *)panel validateURL:(NSURL *)url error:(NSError **)error
{
    (void)panel;
    (void)url;
    (void)error;
    self.validations++;
    return self.accepts;
}
@end

@interface NativeServicePanel : NSSavePanel
@property BOOL serviceStarted;
@end

@implementation NativeServicePanel
- (void)beginServicePanel
{
    self.serviceStarted = YES;
}
@end

@interface NativeSheetWindow : NSObject
@property (nonatomic, copy) void (^completion)(NSInteger);
@property NSInteger returnCode;
@property BOOL ended;
- (void)beginSheet:(id)sheet completionHandler:(void (^)(NSInteger))handler;
- (void)endSheet:(id)sheet returnCode:(NSInteger)code;
@end

@implementation NativeSheetWindow
- (void)beginSheet:(id)sheet completionHandler:(void (^)(NSInteger))handler
{
    (void)sheet;
    self.completion = handler;
}
- (void)endSheet:(id)sheet returnCode:(NSInteger)code
{
    (void)sheet;
    self.returnCode = code;
    self.ended = YES;
}
@end

int main(void)
{
    NSFileManager *manager = [NSFileManager defaultManager];
    NSURL *root = [NSURL fileURLWithPath:
        [NSTemporaryDirectory() stringByAppendingPathComponent:
            [[NSProcessInfo processInfo] globallyUniqueString]]
        isDirectory:YES];
    NSError *error = nil;
    assert([manager createDirectoryAtURL:root withIntermediateDirectories:YES
                              attributes:@{} error:&error]);

    NSSavePanel *save = [NSSavePanel savePanel];
    save.directoryURL = root;
    save.canCreateDirectories = YES;
    [save newFolder:nil];
    assert([save.nameFieldStringValue isEqualToString:@"New Folder"]);
    [save newFolder:nil];
    assert([save.nameFieldStringValue isEqualToString:@"New Folder 1"]);
    save.canCreateDirectories = NO;
    NSString *unchangedName = save.nameFieldStringValue;
    [save newFolder:nil];
    assert([save.nameFieldStringValue isEqualToString:unchangedName]);

    NativePanelDelegate *delegate = [[NativePanelDelegate alloc] init];
    delegate.accepts = YES;
    NSOpenPanel *open = [NSOpenPanel openPanel];
    open.openSaveDelegate = delegate;
    open.canChooseFiles = YES;
    open.canChooseDirectories = YES;
    open.allowsMultipleSelection = YES;
    open.allowedFileTypes = @[@"txt"];
    NSURL *textURL = [root URLByAppendingPathComponent:@"item.txt"];
    NSURL *otherURL = [root URLByAppendingPathComponent:@"item.bin"];
    NSURL *folderURL = [root URLByAppendingPathComponent:@"New Folder"
                                              isDirectory:YES];
    open.finalURLs = @[textURL, otherURL, folderURL,
                       [NSURL URLWithString:@"https://example.invalid/item.txt"]];
    assert(open.URLs.count == 2);
    NSURL *firstURL = [open.URLs objectAtIndex:0];
    NSURL *secondURL = [open.URLs objectAtIndex:1];
    assert([firstURL.pathExtension isEqualToString:@"txt"]);
    assert(secondURL.hasDirectoryPath);
    assert(delegate.validations == 2);

    delegate.accepts = NO;
    open.finalURLs = @[textURL];
    assert(open.URLs.count == 0);
    assert(delegate.validations == 3);

    NativeSheetWindow *window = [[NativeSheetWindow alloc] init];
    __block NSInteger callbackCode = -1;
    [save beginSheetModalForWindow:window
                 completionHandler:^(NSInteger code) { callbackCode = code; }];
    save.nameFieldStringValue = @"result";
    [save ok:nil];
    assert(window.ended && window.returnCode == 1 && callbackCode == 1);
    assert(save.panelCompleted && save.runMode == 0);

    NativeServicePanel *servicePanel = [[NativeServicePanel alloc] init];
    [servicePanel beginSheetModalForWindow:nil completionHandler:nil];
    assert(servicePanel.serviceStarted && servicePanel.runMode == 2);

    assert([manager removeItemAtURL:root error:&error]);
    return 0;
}
