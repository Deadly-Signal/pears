// SPDX-License-Identifier: MIT
#import <AppKit/NSOpenPanel.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSFileManager.h>
#import <Foundation/NSURL.h>
#import <Foundation/NSString.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSFileManager.h>
#import <objc/message.h>
#import <objc/runtime.h>

@interface NSSavePanel (PearsOpenPanelExtensionPolicy)
- (BOOL)_isAllowedExtension:(NSString *)extension;
- (void)_refreshPanelContent;
@end

extern id objc_msgSendSuper2(struct objc_super *superInfo, SEL selector);
// Mach-O symbols carry a leading underscore, so the asm labels must too.
extern BOOL objc_msgSendSuper2Bool(struct objc_super *superInfo, SEL selector)
    __asm__("_objc_msgSendSuper2");
extern void objc_msgSendSuper2VoidBool(struct objc_super *superInfo,
                                      SEL selector, BOOL value)
    __asm__("_objc_msgSendSuper2");

static char PearsOpenResolvesAliasesKey;
static char PearsOpenCanChooseDirectoriesKey;
static char PearsOpenAllowsMultipleSelectionKey;
static char PearsOpenCanChooseFilesKey;
static char PearsOpenCanResolveConflictsKey;
static char PearsOpenCanDownloadContentsKey;

static BOOL PearsOpenFlag(id object, const void *key)
{
    return [objc_getAssociatedObject(object, key) boolValue];
}

static void PearsOpenSetFlag(id object, const void *key, BOOL value)
{
    objc_setAssociatedObject(object, key, @(value),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

@implementation NSOpenPanel

// Keep navigation/model state out of the Tahoe-verified instance layout.
- (NSArray *)directoryEntries
{
    NSURL *directory = self.directoryURL;
    if (directory == nil)
        directory = [NSURL fileURLWithPath:@"." isDirectory:YES];
    NSError *error = nil;
    NSArray *urls = [[NSFileManager defaultManager]
        contentsOfDirectoryAtURL:directory
        includingPropertiesForKeys:@[@"NSURLIsDirectoryKey", @"NSURLIsPackageKey"]
        options:0 error:&error];
    NSMutableArray *entries = [NSMutableArray array];
    for (NSURL *url in urls ?: @[]) {
        NSString *name = url.lastPathComponent;
        if (!self.showsHiddenFiles && [name hasPrefix:@"."])
            continue;
        NSNumber *directoryValue = nil;
        NSNumber *packageValue = nil;
        [url getResourceValue:&directoryValue forKey:@"NSURLIsDirectoryKey"
                        error:NULL];
        [url getResourceValue:&packageValue forKey:@"NSURLIsPackageKey"
                        error:NULL];
        BOOL isDirectory = directoryValue.boolValue;
        if (packageValue.boolValue && !self.treatsFilePackagesAsDirectories)
            isDirectory = NO;
        if (isDirectory) {
            if (self.canChooseDirectories || self.canChooseFiles)
                [entries addObject:url];
        } else if (self.canChooseFiles && [self _isAllowedExtension:url.pathExtension]) {
            [entries addObject:url];
        }
    }
    [entries sortUsingComparator:^NSComparisonResult(NSURL *a, NSURL *b) {
        return [a.lastPathComponent caseInsensitiveCompare:b.lastPathComponent];
    }];
    return [entries copy];
}

- (void)reloadDirectory
{
    // Listings are read from disk on demand, so this is an explicit refresh
    // hook for UI adapters without retaining stale directory contents.
    (void)self.directoryEntries;
    [self _refreshPanelContent];
}

- (void)navigateToURL:(NSURL *)url
{
    if (![url isKindOfClass:[NSURL class]] || !url.isFileURL)
        return;
    BOOL directory = NO;
    if (![[NSFileManager defaultManager] fileExistsAtPath:url.path
                                             isDirectory:&directory] ||
        !directory)
        return;
    self.directoryURL = url;
    self.nameFieldStringValue = @"";
    self.finalURLs = @[];
    [self reloadDirectory];
}

- (void)navigateUp:(id)sender
{
    (void)sender;
    NSURL *parent = [self.directoryURL URLByDeletingLastPathComponent];
    if (parent != nil && ![parent.path isEqualToString:self.directoryURL.path])
        [self navigateToURL:parent];
}

- (void)selectURLs:(NSArray *)urls
{
    NSMutableArray *selection = [NSMutableArray array];
    for (NSURL *url in urls) {
        if (selection.count != 0 && !self.allowsMultipleSelection)
            break;
        BOOL present = NO;
        for (NSURL *entry in self.directoryEntries)
            if ([entry.path isEqualToString:url.path]) { present = YES; break; }
        if (present)
            [selection addObject:url];
    }
    self.finalURLs = selection;
}

+ (instancetype)openPanel
{
    NSOpenPanel *panel = [[self alloc] init];
    if (panel != nil) {
        panel.canChooseFiles = YES;
        panel.canChooseDirectories = NO;
        panel.allowsMultipleSelection = NO;
        panel.resolvesAliases = YES;
    }
    return panel;
}

- (BOOL)resolvesAliases { return PearsOpenFlag(self, &PearsOpenResolvesAliasesKey); }
- (void)setResolvesAliases:(BOOL)value { PearsOpenSetFlag(self, &PearsOpenResolvesAliasesKey, value); }
- (BOOL)canChooseDirectories { return PearsOpenFlag(self, &PearsOpenCanChooseDirectoriesKey); }
- (void)setCanChooseDirectories:(BOOL)value
{
    PearsOpenSetFlag(self, &PearsOpenCanChooseDirectoriesKey, value);
    [self _refreshPanelContent];
}
- (BOOL)allowsMultipleSelection { return PearsOpenFlag(self, &PearsOpenAllowsMultipleSelectionKey); }
- (void)setAllowsMultipleSelection:(BOOL)value
{
    PearsOpenSetFlag(self, &PearsOpenAllowsMultipleSelectionKey, value);
    [self _refreshPanelContent];
}
- (BOOL)canChooseFiles { return PearsOpenFlag(self, &PearsOpenCanChooseFilesKey); }
- (void)setCanChooseFiles:(BOOL)value
{
    PearsOpenSetFlag(self, &PearsOpenCanChooseFilesKey, value);
    [self _refreshPanelContent];
}
- (BOOL)canResolveUbiquitousConflicts { return PearsOpenFlag(self, &PearsOpenCanResolveConflictsKey); }
- (void)setCanResolveUbiquitousConflicts:(BOOL)value { PearsOpenSetFlag(self, &PearsOpenCanResolveConflictsKey, value); }
- (BOOL)canDownloadUbiquitousContents { return PearsOpenFlag(self, &PearsOpenCanDownloadContentsKey); }
- (void)setCanDownloadUbiquitousContents:(BOOL)value { PearsOpenSetFlag(self, &PearsOpenCanDownloadContentsKey, value); }
- (BOOL)isAccessoryViewDisclosed
{
    // Tahoe delegates disclosure state to NSSavePanel's accessory-view
    // machinery, so query the immediate superclass implementation directly.
    struct objc_super superInfo = { self, [NSOpenPanel class] };
    return objc_msgSendSuper2Bool(&superInfo,
                                  @selector(isAccessoryViewDisclosed));
}
- (void)setAccessoryViewDisclosed:(BOOL)value
{
    // Keep this in NSSavePanel's state; a second associated value could diverge
    // from the actual accessory-view UI state.
    struct objc_super superInfo = { self, [NSOpenPanel class] };
    objc_msgSendSuper2VoidBool(&superInfo,
                               @selector(setAccessoryViewDisclosed:), value);
}
- (NSArray *)URLs
{
    // Tahoe forwards selection results to NSSavePanel. Candidate filtering is
    // performed by the presentation/delegate path, not by this accessor.
    struct objc_super superInfo = { self, [NSSavePanel class] };
    id (*sendSuper)(struct objc_super *, SEL) =
        (id (*)(struct objc_super *, SEL))objc_msgSendSuper2;
    return sendSuper(&superInfo, @selector(URLs));
}
- (NSArray *)filenames
{
    struct objc_super superInfo = { self, [NSSavePanel class] };
    id (*sendSuper)(struct objc_super *, SEL) =
        (id (*)(struct objc_super *, SEL))objc_msgSendSuper2;
    return sendSuper(&superInfo, @selector(filenames));
}
- (id)popUpButton
{
    SEL proxySelector = sel_registerName("serviceProxy");
    id proxy = [self respondsToSelector:proxySelector] ?
        ((id (*)(id, SEL))objc_msgSend)(self, proxySelector) : nil;
    SEL buttonSelector = sel_registerName("popUpButton");
    return [proxy respondsToSelector:buttonSelector] ?
        ((id (*)(id, SEL))objc_msgSend)(proxy, buttonSelector) : nil;
}

- (void)beginForDirectory:(NSString *)directory
                     file:(NSString *)file
                    types:(NSArray *)types
         modelessDelegate:(id)delegate
           didEndSelector:(SEL)selector
              contextInfo:(void *)contextInfo
{
    // Tahoe's implementation configures the inherited save-panel state before
    // beginning a sheet, then bridges completion to the legacy selector.
    if ([directory isKindOfClass:[NSString class]])
        self.directoryURL = [NSURL fileURLWithPath:directory isDirectory:YES];
    if ([file isKindOfClass:[NSString class]])
        self.nameFieldStringValue = file;
    if ([types isKindOfClass:[NSArray class]])
        self.allowedFileTypes = types;

    if (delegate != nil && selector != NULL &&
        [delegate respondsToSelector:selector]) {
        __weak typeof(self) weakSelf = self;
        self.completionHandler = ^(NSInteger result) {
            typeof(self) strongSelf = weakSelf;
            if (strongSelf == nil)
                return;
            void (*invoke)(id, SEL, id, NSInteger, void *) =
                (void (*)(id, SEL, id, NSInteger, void *))objc_msgSend;
            invoke(delegate, selector, strongSelf, result, contextInfo);
        };
    } else {
        self.completionHandler = nil;
    }
    [self beginSheetModalForWindow:nil completionHandler:self.completionHandler];
}

@end
