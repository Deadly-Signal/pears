// SPDX-License-Identifier: MIT
#import <AppKit/NSOpenPanel.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSFileManager.h>
#import <Foundation/NSURL.h>
#import <Foundation/NSString.h>
#import <Foundation/NSArray.h>
#import <objc/message.h>
#import <objc/runtime.h>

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

static NSString *PearsOpenTypeExtension(id type)
{
    NSString *extension = nil;
    if ([type isKindOfClass:[NSString class]]) {
        extension = type;
    } else {
        SEL selector = @selector(preferredFilenameExtension);
        if ([type respondsToSelector:selector]) {
            id (*getExtension)(id, SEL) = (id (*)(id, SEL))objc_msgSend;
            extension = getExtension(type, selector);
        }
    }
    if ([extension hasPrefix:@"."])
        extension = [extension substringFromIndex:1];
    return [extension lowercaseString];
}

static BOOL PearsOpenPanelAllowsExtension(NSURL *url, NSArray *types)
{
    if (types.count == 0)
        return YES;
    // TODO: Use UTType conformance once its open target API is available; this
    // fallback currently compares preferred filename extensions.
    NSString *extension = [url.pathExtension lowercaseString] ?: @"";
    if (extension.length == 0)
        return NO;
    for (id type in types) {
        NSString *allowed = PearsOpenTypeExtension(type);
        if ([allowed isEqualToString:extension])
            return YES;
    }
    return NO;
}

static BOOL PearsOpenPanelAllowsURL(NSOpenPanel *panel, NSURL *candidate,
                                    NSURL **normalizedURL)
{
    if (![candidate isKindOfClass:[NSURL class]])
        return NO;
    NSURL *url = candidate.isFileURL ? [candidate standardizedURL] : candidate;
    if (panel.resolvesAliases && url.isFileURL) {
        // NSURL alias resolution is optional on the host Foundation; use the
        // standard API when supplied by the target runtime.
        SEL resolveSelector =
            sel_registerName("URLByResolvingAliasFileAtURL:options:error:");
        if ([NSURL respondsToSelector:resolveSelector]) {
            NSURL *(*resolve)(id, SEL, id, NSUInteger, NSError **) =
                (NSURL *(*)(id, SEL, id, NSUInteger, NSError **))objc_msgSend;
            NSURL *resolved = resolve(NSURL.class, resolveSelector, url, 0, NULL);
            if (resolved != nil)
                url = [resolved standardizedURL];
        }
    }
    BOOL isDirectory = NO;
    BOOL exists = NO;
    if (url.isFileURL && url.path != nil) {
        exists = [[NSFileManager defaultManager] fileExistsAtPath:url.path
                                                      isDirectory:&isDirectory];
    }
    if (exists) {
        if (isDirectory ? !panel.canChooseDirectories : !panel.canChooseFiles)
            return NO;
    } else if (!panel.canChooseFiles) {
        // Without a resolvable directory entry, an unknown URL cannot satisfy
        // a directories-only selection policy.
        return NO;
    }
    if (!isDirectory && !PearsOpenPanelAllowsExtension(url,
                                                       panel.allowedContentTypes))
        return NO;
    *normalizedURL = url;
    return YES;
}

static BOOL PearsOpenPanelDelegateAllowsURL(NSOpenPanel *panel, NSURL *url)
{
    id delegate = panel.openSaveDelegate;
    SEL selector = sel_registerName("panel:validateURL:error:");
    if (delegate == nil || ![delegate respondsToSelector:selector])
        return YES;

    NSError *error = nil;
    BOOL (*validateURL)(id, SEL, id, id, NSError **) =
        (BOOL (*)(id, SEL, id, id, NSError **))objc_msgSend;
    return validateURL(delegate, selector, panel, url, &error);
}

@implementation NSOpenPanel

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
- (void)setCanChooseDirectories:(BOOL)value { PearsOpenSetFlag(self, &PearsOpenCanChooseDirectoriesKey, value); }
- (BOOL)allowsMultipleSelection { return PearsOpenFlag(self, &PearsOpenAllowsMultipleSelectionKey); }
- (void)setAllowsMultipleSelection:(BOOL)value { PearsOpenSetFlag(self, &PearsOpenAllowsMultipleSelectionKey, value); }
- (BOOL)canChooseFiles { return PearsOpenFlag(self, &PearsOpenCanChooseFilesKey); }
- (void)setCanChooseFiles:(BOOL)value { PearsOpenSetFlag(self, &PearsOpenCanChooseFilesKey, value); }
- (BOOL)canResolveUbiquitousConflicts { return PearsOpenFlag(self, &PearsOpenCanResolveConflictsKey); }
- (void)setCanResolveUbiquitousConflicts:(BOOL)value { PearsOpenSetFlag(self, &PearsOpenCanResolveConflictsKey, value); }
- (BOOL)canDownloadUbiquitousContents { return PearsOpenFlag(self, &PearsOpenCanDownloadContentsKey); }
- (void)setCanDownloadUbiquitousContents:(BOOL)value { PearsOpenSetFlag(self, &PearsOpenCanDownloadContentsKey, value); }
- (BOOL)isAccessoryViewDisclosed
{
    SEL selector = @selector(isAccessoryViewDisclosed);
    if (![super respondsToSelector:selector])
        return NO;
    BOOL (*getDisclosed)(id, SEL) = (BOOL (*)(id, SEL))objc_msgSend;
    return getDisclosed(self, selector);
}
- (void)setAccessoryViewDisclosed:(BOOL)value
{
    // Tahoe delegates disclosure state to NSSavePanel's accessory-view
    // machinery; keeping a second associated value would diverge from UI state.
    SEL selector = @selector(setAccessoryViewDisclosed:);
    if (![super respondsToSelector:selector])
        return;
    void (*setDisclosed)(id, SEL, BOOL) =
        (void (*)(id, SEL, BOOL))objc_msgSend;
    setDisclosed(self, selector, value);
}
- (NSArray *)URLs
{
    NSArray *candidates = self.finalURLs;
    if (candidates.count == 0 || (!self.canChooseFiles && !self.canChooseDirectories))
        return @[];

    NSMutableArray *accepted = [[NSMutableArray alloc] init];
    for (id candidate in candidates) {
        NSURL *url = nil;
        if (!PearsOpenPanelAllowsURL(self, candidate, &url) ||
            !PearsOpenPanelDelegateAllowsURL(self, url) ||
            [accepted containsObject:url])
            continue;
        [accepted addObject:url];
        if (!self.allowsMultipleSelection)
            break;
    }
    return [accepted copy];
}
- (NSArray *)filenames
{
    NSMutableArray *paths = [[NSMutableArray alloc] init];
    for (NSURL *url in self.URLs) {
        NSString *path = url.path;
        if (path != nil)
            [paths addObject:path];
    }
    return paths;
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
        self.allowedContentTypes = types;

    if ([delegate respondsToSelector:selector] && selector != NULL) {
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
