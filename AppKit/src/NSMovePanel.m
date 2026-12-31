// SPDX-License-Identifier: MIT
#import <AppKit/NSMovePanel.h>
#import <Foundation/NSFileManager.h>
#import <objc/runtime.h>

static char PearsMoveDirectoryURLKey;
static char PearsMovePromptKey;
static char PearsMoveFinalURLKey;

@implementation NSMovePanel

+ (instancetype)movePanel { return [[self alloc] init]; }

- (instancetype)init
{
    self = [super init];
    if (self != nil)
        _fileName = [@"" copy];
    return self;
}

- (NSString *)fileName { return _fileName; }
- (void)setFileName:(NSString *)value { _fileName = [value copy] ?: @""; }
- (NSURL *)initialURL { return _initialURL; }
- (void)setInitialURL:(NSURL *)value { _initialURL = value; }
- (NSURL *)directoryURL
{
    return objc_getAssociatedObject(self, &PearsMoveDirectoryURLKey);
}
- (void)setDirectoryURL:(NSURL *)value
{
    objc_setAssociatedObject(self, &PearsMoveDirectoryURLKey, value,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (NSString *)prompt
{
    return objc_getAssociatedObject(self, &PearsMovePromptKey);
}
- (void)setPrompt:(NSString *)value
{
    objc_setAssociatedObject(self, &PearsMovePromptKey, [value copy],
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (NSURL *)finalURL
{
    return objc_getAssociatedObject(self, &PearsMoveFinalURLKey);
}
- (void)beginSheetModalForWindow:(id)window
               completionHandler:(void (^)(NSInteger))handler
{
    _parentWindow = window;
    _completionHandler = [handler copy];
    _retainedSelf = self;
    NSURL *parentURL = self.initialURL.URLByDeletingLastPathComponent;
    self.directoryURL = parentURL;
}
- (void)beginWithCompletionHandler:(void (^)(NSInteger))handler
{
    [self beginSheetModalForWindow:nil completionHandler:handler];
}
- (void)ok:(id)sender
{
    (void)sender;
    NSURL *directory = self.directoryURL;
    if (directory == nil || self.fileName.length == 0)
        return;
    NSURL *candidate = [directory URLByAppendingPathComponent:self.fileName];
    if (![NSFileManager.defaultManager fileExistsAtPath:candidate.path])
        return;
    objc_setAssociatedObject(self, &PearsMoveFinalURLKey, candidate,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    void (^handler)(NSInteger) = _completionHandler;
    _completionHandler = nil;
    _retainedSelf = nil;
    if (handler != nil)
        handler(1);
}
- (void)cancel:(id)sender
{
    (void)sender;
    objc_setAssociatedObject(self, &PearsMoveFinalURLKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    void (^handler)(NSInteger) = _completionHandler;
    _completionHandler = nil;
    _retainedSelf = nil;
    if (handler != nil)
        handler(0);
}

@end
