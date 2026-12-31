// SPDX-License-Identifier: MIT
// Cross-link fixture for the open/save panel UI and file-operation model.
#import <AppKit/NSOpenPanel.h>
#import <AppKit/NSEvent.h>
#import <AppKit/NSView.h>
#import <Foundation/NSFileManager.h>
#import <Foundation/NSString.h>
#import <Foundation/NSURL.h>
#import <Foundation/NSUUID.h>

@interface NSOpenPanel (DirectoryModelFixture)
- (NSArray *)directoryEntries;
- (void)reloadDirectory;
- (void)navigateToURL:(NSURL *)url;
- (void)navigateUp:(id)sender;
- (void)selectURLs:(NSArray *)urls;
@end

@interface PanelOpsDelegate : NSObject <NSOpenSavePanelDelegate>
@property BOOL accepts;
@property BOOL allowsOverwrite;
@property NSUInteger validations;
@property NSUInteger enableChecks;
@end

@implementation PanelOpsDelegate
- (BOOL)panel:(NSSavePanel *)panel validateURL:(NSURL *)url error:(NSError **)error
{
    (void)panel;
    (void)url;
    (void)error;
    self.validations++;
    return self.accepts;
}
- (BOOL)panel:(NSSavePanel *)panel shouldEnableURL:(NSURL *)url
{
    (void)panel;
    (void)url;
    self.enableChecks++;
    return YES;
}
- (BOOL)panel:(NSSavePanel *)panel shouldOverwriteURL:(NSURL *)url
{
    (void)panel;
    (void)url;
    return self.allowsOverwrite;
}
@end

static BOOL PearsPanelOpsWrite(NSString *path)
{
    return [@"" writeToFile:path atomically:YES
                   encoding:NSUTF8StringEncoding error:NULL];
}

static NSInteger PearsPanelOpsRun(NSString *root)
{
    NSFileManager *manager = [NSFileManager defaultManager];
    NSString *child = [root stringByAppendingPathComponent:@"child"];
    NSString *text = [root stringByAppendingPathComponent:@"alpha.txt"];
    NSString *other = [root stringByAppendingPathComponent:@"beta.pdf"];
    NSString *hidden = [root stringByAppendingPathComponent:@".secret.txt"];
    if (![manager createDirectoryAtPath:child withIntermediateDirectories:NO
                             attributes:@{} error:NULL] ||
        !PearsPanelOpsWrite(text) || !PearsPanelOpsWrite(other) ||
        !PearsPanelOpsWrite(hidden))
        return 1;

    NSOpenPanel *open = [NSOpenPanel openPanel];
    open.directoryURL = [NSURL fileURLWithPath:root isDirectory:YES];
    open.allowedFileTypes = @[@"txt"];
    NSArray *entries = [open directoryEntries];
    if (entries.count != 2)
        return 2;
    if (open.contentView == nil || open.contentView.subviews.count < 6)
        return 3;
    PanelOpsDelegate *delegate = [[PanelOpsDelegate alloc] init];
    delegate.accepts = YES;
    open.delegate = delegate;
    [open reloadDirectory];
    if (delegate.enableChecks == 0)
        return 4;

    open.canChooseDirectories = YES;
    open.allowsMultipleSelection = YES;
    open.showsHiddenFiles = YES;
    entries = [open directoryEntries];
    NSURL *childURL = [NSURL fileURLWithPath:child isDirectory:YES];
    [open selectURLs:@[[NSURL fileURLWithPath:text], childURL]];
    if (open.URLs.count != 2 || entries.count != 3)
        return 5;
    [open navigateToURL:childURL];
    [open navigateUp:nil];
    if (![open.directoryURL.path isEqualToString:root])
        return 6;

    __block NSInteger completion = -1;
    open.completionHandler = ^(NSInteger result) { completion = result; };
    NSEvent *escape = [NSEvent keyEventWithType:NSEventTypeKeyDown
        location:NSZeroPoint modifierFlags:0 timestamp:0 windowNumber:0
        context:nil characters:@"\033" charactersIgnoringModifiers:@"\033"
        isARepeat:NO keyCode:53];
    [open keyDown:escape];
    if (completion != 0)
        return 7;

    NSSavePanel *save = [NSSavePanel savePanel];
    save.directoryURL = [NSURL fileURLWithPath:root isDirectory:YES];
    save.allowedFileTypes = @[@"txt"];
    save.nameFieldStringValue = @"new";
    save.finalURL = [save.directoryURL URLByAppendingPathComponent:
        save.nameFieldStringValue];
    if (![save.URL.lastPathComponent isEqualToString:@"new.txt"])
        return 8;
    save.canCreateDirectories = YES;
    [save newFolder:nil];
    if (![manager fileExistsAtPath:
        [root stringByAppendingPathComponent:@"New Folder"]])
        return 9;

    delegate = [[PanelOpsDelegate alloc] init];
    delegate.accepts = NO;
    save.delegate = delegate;
    NSURL *previous = save.URL;
    save.finalURL = [NSURL fileURLWithPath:
        [root stringByAppendingPathComponent:@"rejected.txt"]];
    if (save.URL != previous || delegate.validations == 0)
        return 10;

    NSString *existingPath = [root stringByAppendingPathComponent:@"replace.txt"];
    if (!PearsPanelOpsWrite(existingPath))
        return 11;
    delegate.accepts = YES;
    delegate.allowsOverwrite = NO;
    save.nameFieldStringValue = @"replace.txt";
    save.finalURL = [NSURL fileURLWithPath:existingPath];
    __block NSInteger saveCompletion = -1;
    save.completionHandler = ^(NSInteger result) { saveCompletion = result; };
    [save ok:nil];
    if (saveCompletion != -1)
        return 12;
    delegate.allowsOverwrite = YES;
    [save ok:nil];
    if (saveCompletion != 1)
        return 13;

    NSSavePanel *cancelPanel = [NSSavePanel savePanel];
    cancelPanel.directoryURL = [NSURL fileURLWithPath:root isDirectory:YES];
    cancelPanel.nameFieldStringValue = @"return.txt";
    __block NSInteger cancelCompletion = -1;
    cancelPanel.completionHandler = ^(NSInteger result) {
        cancelCompletion = result;
    };
    NSEvent *returnKey = [NSEvent keyEventWithType:NSEventTypeKeyDown
        location:NSZeroPoint modifierFlags:0 timestamp:0 windowNumber:0
        context:nil characters:@"\r" charactersIgnoringModifiers:@"\r"
        isARepeat:NO keyCode:36];
    [cancelPanel keyDown:returnKey];
    if (cancelCompletion != 1)
        return 14;
    return 0;
}

int main(void)
{
    NSFileManager *manager = [NSFileManager defaultManager];
    NSString *root = [NSTemporaryDirectory()
        stringByAppendingPathComponent:[[NSUUID UUID] UUIDString]];
    NSInteger result = 1;
    if ([manager createDirectoryAtPath:root withIntermediateDirectories:NO
                            attributes:@{} error:NULL])
        result = PearsPanelOpsRun(root);
    NSError *cleanupError = nil;
    if ([manager fileExistsAtPath:root] &&
        ![manager removeItemAtPath:root error:&cleanupError])
        return 99;
    return (int)result;
}
