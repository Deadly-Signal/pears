// SPDX-License-Identifier: MIT
#import <AppKit/NSSavePanel.h>
#import <AppKit/NSOpenPanel.h>
#import <AppKit/NSView.h>
#import <AppKit/NSApplication.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>
#import <Foundation/NSURL.h>
#import <Foundation/NSFileManager.h>
#import <AppKit/NSAlert.h>
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wnullability-completeness"
#import <UniformTypeIdentifiers/UTType.h>
#pragma clang diagnostic pop
#import <objc/message.h>
#import <objc/runtime.h>

@interface NSSavePanel (PearsExtensionValidation)
- (BOOL)_isAllowedExtension:(NSString *)extension;
@end

static char PearsSaveContentTypeNamesKey;
static char PearsSaveDirectoryURLKey;
static char PearsSaveAllowsOtherFileTypesKey;
static char PearsSaveAccessoryViewKey;
static char PearsSaveAccessoryViewDisclosedKey;
static char PearsSaveExpandedKey;
static char PearsSaveCanCreateDirectoriesKey;
static char PearsSaveCanSelectHiddenExtensionKey;
static char PearsSaveTreatsPackagesAsDirectoriesKey;
static char PearsSavePromptKey;
static char PearsSaveNameFieldLabelKey;
static char PearsSaveNameFieldStringKey;
static char PearsSaveMessageKey;
static char PearsSaveShowsHiddenFilesKey;
static char PearsSaveShowsTagFieldKey;
static char PearsSaveTagNamesKey;
static char PearsSaveIdentifierKey;
static char PearsSaveSheetParentKey;
static char PearsSaveSheetParentWasKeyKey;
static char PearsSaveModalRunningKey;
static char PearsSaveReturnCodeKey;
static char PearsSaveNewFolderCountKey;
static char PearsSaveShowsContentTypesExclusiveKey;
static char PearsSaveScopedURLsKey;
static char PearsSaveServiceErrorKey;
static char PearsSaveRequiredFileTypeKey;

// Private service implementations have varied across macOS releases. Bind the
// callback contract locally and use it only after runtime selector probing.
@protocol PearsOpenSavePanelService
- (void)beginServicePanelWithCompletionHandler:(void (^)(NSInteger, NSError *))handler;
@optional
- (void)cancelServicePanel;
@end

enum { PearsSavePanelCancel = 0, PearsSavePanelOK = 1 };

static void PearsSaveComplete(NSSavePanel *panel, NSInteger result)
{
    if (panel.panelCompleted)
        return;
    panel.panelCompleted = YES;
    panel.runMode = 0;
    objc_setAssociatedObject(panel, &PearsSaveReturnCodeKey, @(result),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    id parent = objc_getAssociatedObject(panel, &PearsSaveSheetParentKey);
    BOOL parentWasKey = [objc_getAssociatedObject(
        panel, &PearsSaveSheetParentWasKeyKey) boolValue];
    objc_setAssociatedObject(panel, &PearsSaveSheetParentKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(panel, &PearsSaveSheetParentWasKeyKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (parent != nil && [parent respondsToSelector:
        @selector(endSheet:returnCode:)]) {
        ((void (*)(id, SEL, id, NSInteger))objc_msgSend)(
            parent, @selector(endSheet:returnCode:), panel, result);
        if (parentWasKey &&
            [parent respondsToSelector:@selector(makeKeyWindow)])
            ((void (*)(id, SEL))objc_msgSend)(parent, @selector(makeKeyWindow));
    } else if ([objc_getAssociatedObject(panel, &PearsSaveModalRunningKey)
                    boolValue]) {
        [[NSApplication sharedApplication] stopModalWithCode:result];
    } else {
        [panel orderOut:nil];
    }
    void (^handler)(NSInteger) = panel.completionHandler;
    panel.completionHandler = nil;
    if (handler != nil)
        handler(result);
}

static void PearsSaveReportServiceError(NSSavePanel *panel, NSError *error)
{
    if (error == nil)
        return;
    objc_setAssociatedObject(panel, &PearsSaveServiceErrorKey, error,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    id delegate = panel.openSaveDelegate;
    SEL selector = sel_registerName("panel:didFailWithError:");
    if (delegate != nil && [delegate respondsToSelector:selector]) {
        ((void (*)(id, SEL, id, id))objc_msgSend)(delegate, selector, panel,
                                                  error);
    }
}

static BOOL PearsSavePanelDelegateValidatesURL(NSSavePanel *panel, NSURL *url,
                                                NSError **outError)
{
    if (outError != NULL)
        *outError = nil;
    if (url == nil)
        return YES;
    id delegate = panel.openSaveDelegate;
    SEL enableSelector = sel_registerName("panel:shouldEnableURL:");
    if (delegate != nil && [delegate respondsToSelector:enableSelector]) {
        BOOL (*shouldEnable)(id, SEL, id, id) =
            (BOOL (*)(id, SEL, id, id))objc_msgSend;
        if (!shouldEnable(delegate, enableSelector, panel, url))
            return NO;
    }
    SEL selector = sel_registerName("panel:validateURL:error:");
    if (delegate == nil || ![delegate respondsToSelector:selector])
        return YES;

    NSError *error = nil;
    BOOL (*validateURL)(id, SEL, id, id, NSError **) =
        (BOOL (*)(id, SEL, id, id, NSError **))objc_msgSend;
    BOOL valid = validateURL(delegate, selector, panel, url, &error);
    if (!valid && outError != NULL)
        *outError = error;
    return valid;
}

static BOOL PearsSaveURLIsUsable(NSSavePanel *panel, NSURL *url,
                                 NSError **outError)
{
    if (outError != NULL)
        *outError = nil;
    if (url == nil || !url.isFileURL)
        return NO;

    // On runtimes that expose bookmark APIs, round-trip the selected URL
    // through bookmark data before checking access. This gives sandboxed
    // providers a chance to refresh a stale location without requiring newer
    // SDK declarations in this clean-room framework.
    SEL makeBookmark = sel_registerName(
        "bookmarkDataWithOptions:includingResourceValuesForKeys:relativeToURL:error:");
    SEL resolveBookmark = sel_registerName(
        "URLByResolvingBookmarkData:options:relativeToURL:bookmarkDataIsStale:error:");
    Class urlClass = (Class)objc_getClass("NSURL");
    if ([url respondsToSelector:makeBookmark] && urlClass != Nil &&
        [urlClass respondsToSelector:resolveBookmark]) {
        NSError *bookmarkError = nil;
        id (*make)(id, SEL, NSUInteger, id, id, NSError **) =
            (id (*)(id, SEL, NSUInteger, id, id, NSError **))objc_msgSend;
        NSData *bookmark = make(url, makeBookmark, 0, nil, nil, &bookmarkError);
        if (bookmark != nil) {
            BOOL stale = NO;
            id (*resolve)(id, SEL, id, NSUInteger, id, BOOL *, NSError **) =
                (id (*)(id, SEL, id, NSUInteger, id, BOOL *, NSError **))objc_msgSend;
            NSURL *resolved = resolve((id)urlClass, resolveBookmark, bookmark, 0,
                                      nil, &stale, &bookmarkError);
            if ([resolved isKindOfClass:urlClass] && resolved.isFileURL)
                url = resolved;
        }
        if (bookmarkError != nil && outError != NULL)
            *outError = bookmarkError;
    }

    BOOL isOpenPanel = [panel isKindOfClass:[NSOpenPanel class]];
    BOOL scoped = NO;
    SEL startSelector = sel_registerName("startAccessingSecurityScopedResource");
    SEL stopSelector = sel_registerName("stopAccessingSecurityScopedResource");
    BOOL supportsScopedAccess = [url respondsToSelector:startSelector];
    if (supportsScopedAccess) {
        BOOL (*start)(id, SEL) = (BOOL (*)(id, SEL))objc_msgSend;
        scoped = start(url, startSelector);
        if (!scoped) {
            if (outError != NULL)
                *outError = [NSError errorWithDomain:@"NSCocoaErrorDomain"
                    code:257 userInfo:@{ NSLocalizedDescriptionKey:
                        @"Security-scoped access to the selected URL was denied." }];
            return NO;
        }
    }
    BOOL usable = YES;
    NSError *error = nil;
    NSFileManager *manager = [NSFileManager defaultManager];
    BOOL isDirectory = NO;
    BOOL exists = [manager fileExistsAtPath:url.path isDirectory:&isDirectory];
    if (isOpenPanel) {
        NSOpenPanel *openPanel = (NSOpenPanel *)panel;
        usable = exists &&
            (isDirectory ? openPanel.canChooseDirectories :
                           openPanel.canChooseFiles) &&
            (isDirectory || [panel _isAllowedExtension:url.pathExtension]);
        if (!usable)
            error = [NSError errorWithDomain:@"NSCocoaErrorDomain" code:260
                userInfo:@{ NSLocalizedDescriptionKey:
                    @"The selected item is not available or is not allowed." }];
    } else {
        usable = exists && isDirectory ? NO : YES;
        NSURL *directory = panel.directoryURL;
        if (usable && directory != nil && directory.isFileURL) {
            BOOL parentIsDirectory = NO;
            if (![manager fileExistsAtPath:directory.path
                               isDirectory:&parentIsDirectory] ||
                !parentIsDirectory) {
                usable = NO;
                error = [NSError errorWithDomain:@"NSCocoaErrorDomain" code:4
                    userInfo:@{ NSLocalizedDescriptionKey:
                        @"The destination directory does not exist." }];
            }
        }
    }
    if (scoped && [url respondsToSelector:stopSelector]) {
        void (*stop)(id, SEL) = (void (*)(id, SEL))objc_msgSend;
        stop(url, stopSelector);
    }
    if (usable && !PearsSavePanelDelegateValidatesURL(panel, url, &error))
        usable = NO;
    if (!usable && outError != NULL)
        *outError = error;
    return usable;
}

static void PearsSaveStopScopedURLs(NSSavePanel *panel)
{
    NSArray *urls = objc_getAssociatedObject(panel, &PearsSaveScopedURLsKey);
    SEL stopSelector = sel_registerName("stopAccessingSecurityScopedResource");
    for (NSURL *url in urls) {
        if ([url respondsToSelector:stopSelector]) {
            void (*stop)(id, SEL) = (void (*)(id, SEL))objc_msgSend;
            stop(url, stopSelector);
        }
    }
    objc_setAssociatedObject(panel, &PearsSaveScopedURLsKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static void PearsSaveRetainScopedURL(NSSavePanel *panel, NSURL *url)
{
    SEL startSelector = sel_registerName("startAccessingSecurityScopedResource");
    if (![url respondsToSelector:startSelector])
        return;
    BOOL (*start)(id, SEL) = (BOOL (*)(id, SEL))objc_msgSend;
    if (!start(url, startSelector))
        return;
    NSMutableArray *urls = [objc_getAssociatedObject(panel,
        &PearsSaveScopedURLsKey) mutableCopy] ?: [NSMutableArray array];
    [urls addObject:url];
    objc_setAssociatedObject(panel, &PearsSaveScopedURLsKey, urls,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static void PearsSaveApplyExtensionHidden(NSSavePanel *panel)
{
    Ivar fieldIvar = class_getInstanceVariable([panel class], "_nameField");
    id field = fieldIvar == NULL ? nil : object_getIvar(panel, fieldIvar);
    if (field == nil)
        return;

    SEL selector = sel_registerName("setExtensionHidden:");
    if ([field respondsToSelector:selector])
        ((void (*)(id, SEL, BOOL))objc_msgSend)(
            field, selector, panel.isExtensionHidden);
}

static NSString *PearsSavePreferredExtension(id contentType)
{
    SEL selector = sel_registerName("preferredFilenameExtension");
    if (contentType == nil || ![contentType respondsToSelector:selector])
        return nil;
    id (*send)(id, SEL) = (id (*)(id, SEL))objc_msgSend;
    id extension = send(contentType, selector);
    return [extension isKindOfClass:[NSString class]] &&
            [extension length] > 0 ? extension : nil;
}

static id PearsSaveTypeForExtension(NSArray *types, NSString *extension)
{
    if (extension.length == 0)
        return nil;
    for (id type in types) {
        NSString *candidate = PearsSavePreferredExtension(type);
        if (candidate != nil &&
            [candidate caseInsensitiveCompare:extension] == NSOrderedSame)
            return type;
    }
    return nil;
}

static BOOL PearsSaveIsContentType(id contentType)
{
    if (contentType == nil)
        return NO;

    // UTType objects expose this stable filename-extension API. Keep support
    // for lightweight compatible objects used by clients and tests.
    SEL selector = sel_registerName("preferredFilenameExtension");
    if (![contentType respondsToSelector:selector])
        return NO;
    id (*send)(id, SEL) = (id (*)(id, SEL))objc_msgSend;
    id extension = send(contentType, selector);
    return [extension isKindOfClass:[NSString class]];
}

static BOOL PearsSaveContentTypesEqual(id first, id second)
{
    if (first == second)
        return YES;
    if (first == nil || second == nil)
        return NO;

    SEL identifierSelector = sel_registerName("identifier");
    if ([first respondsToSelector:identifierSelector] &&
        [second respondsToSelector:identifierSelector]) {
        id (*send)(id, SEL) = (id (*)(id, SEL))objc_msgSend;
        id firstIdentifier = send(first, identifierSelector);
        id secondIdentifier = send(second, identifierSelector);
        if ([firstIdentifier isKindOfClass:[NSString class]] &&
            [secondIdentifier isKindOfClass:[NSString class]])
            return [firstIdentifier isEqualToString:secondIdentifier];
    }
    return [first isEqual:second];
}

static id PearsSaveMatchingContentType(NSArray *types, id soughtType)
{
    for (id type in types) {
        if (PearsSaveContentTypesEqual(type, soughtType))
            return type;
    }
    return nil;
}

static NSString *PearsSaveSanitizeFilename(NSString *filename)
{
    if (filename == nil || filename.length == 0)
        return filename ?: @"";

    NSMutableString *sanitized = [NSMutableString stringWithCapacity:filename.length];
    BOOL changed = NO;
    for (NSUInteger index = 0; index < filename.length; index++) {
        unichar character = [filename characterAtIndex:index];
        BOOL invalid = character == 2 || character == 3 ||
            (character >= 10 && character <= 13) || character == 0x85;
        if (invalid) {
            [sanitized appendString:@" "];
            changed = YES;
        } else {
            [sanitized appendString:[filename substringWithRange:NSMakeRange(index, 1)]];
        }
    }
    return changed ? sanitized : filename;
}

static NSURL *PearsSaveURLByApplyingCurrentExtension(NSSavePanel *panel,
                                                     NSURL *url)
{
    if (url == nil || !url.isFileURL || panel.allowsOtherFileTypes)
        return url;
    NSString *extension = panel.currentExtension;
    if (extension.length == 0)
        return url;

    NSString *existing = url.pathExtension;
    if ([existing caseInsensitiveCompare:extension] == NSOrderedSame)
        return url;
    if (PearsSaveTypeForExtension(panel.allowedContentTypes, existing) != nil)
        return url;

    NSURL *baseURL = existing.length == 0 ? url : [url URLByDeletingPathExtension];
    return [baseURL URLByAppendingPathExtension:extension] ?: url;
}

static id PearsSaveGet(id object, const void *key)
{
    return objc_getAssociatedObject(object, key);
}

static void PearsSaveSet(id object, const void *key, id value, BOOL copyValue)
{
    id stored = copyValue ? [value copy] : value;
    objc_setAssociatedObject(object, key, stored,
        OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static BOOL PearsSaveFlag(id object, const void *key)
{
    return [PearsSaveGet(object, key) boolValue];
}

static void PearsSaveSetFlag(id object, const void *key, BOOL value)
{
    PearsSaveSet(object, key, @(value), NO);
}

@interface NSSavePanel ()
- (void)_prepareForReuse;
- (BOOL)_isAllowedExtension:(NSString *)extension;
@end

@implementation NSSavePanel

+ (instancetype)savePanel
{
    return [[self alloc] init];
}

- (instancetype)init
{
    self = [super init];
    if (self != nil) {
        _allowedContentTypes = @[];
        _finalURLs = @[];
        _customActions = @[];
        _showsContentTypes = NO;
        _extensionHiddenState = 0;
        _runMode = 0;
        _lastReportedAccessorySize = NSMakeSize(0.0, 0.0);
    }
    return self;
}

- (NSDictionary *)contentTypeNames { return PearsSaveGet(self, &PearsSaveContentTypeNamesKey); }
- (void)setContentTypeNames:(NSDictionary *)value { PearsSaveSet(self, &PearsSaveContentTypeNamesKey, value, YES); }
- (NSString *)currentExtension
{
    NSString *required = self.requiredFileType;
    if (required.length != 0)
        return [required hasPrefix:@"."] ? [required substringFromIndex:1] :
                                          required;
    NSString *preferred = PearsSavePreferredExtension(self.currentContentType);
    if (preferred != nil)
        return preferred;
    NSString *typedExtension =
        [[NSURL fileURLWithPath:self.nameFieldStringValue ?: @""] pathExtension];
    id matchingType = PearsSaveTypeForExtension(self.allowedContentTypes,
                                                typedExtension);
    return PearsSavePreferredExtension(matchingType);
}
- (id)advanceToRunPhaseIfNeededSemaphore { return _advanceToRunPhaseIfNeededSemaphore; }
- (void)setAdvanceToRunPhaseIfNeededSemaphore:(id)value { _advanceToRunPhaseIfNeededSemaphore = value; }
- (NSSize)lastReportedAccessorySize { return _lastReportedAccessorySize; }
- (void)setLastReportedAccessorySize:(NSSize)value { _lastReportedAccessorySize = value; }
- (void (^)(NSInteger))completionHandler
{
    return (void (^)(NSInteger))_completionHandler;
}
- (void)setCompletionHandler:(void (^)(NSInteger))value
{
    _completionHandler = [value copy];
}
- (id<NSOpenSavePanelDelegate>)openSaveDelegate { return _openSaveDelegate; }
- (void)setOpenSaveDelegate:(id<NSOpenSavePanelDelegate>)value { _openSaveDelegate = value; }
- (NSSavePanel *)retainedSelf { return _retainedSelf; }
- (void)setRetainedSelf:(NSSavePanel *)value { _retainedSelf = value; }
- (NSURL *)finalURL { return _finalURL; }
- (void)setFinalURL:(NSURL *)value
{
    id previousContentType = _currentContentType;
    id matchingType = PearsSaveTypeForExtension(_allowedContentTypes,
                                                value.pathExtension);
    if (matchingType != nil)
        _currentContentType = matchingType;
    NSURL *candidate = PearsSaveURLByApplyingCurrentExtension(self, value);
    NSError *validationError = nil;
    if (!PearsSavePanelDelegateValidatesURL(self, candidate, &validationError)) {
        _currentContentType = previousContentType;
        PearsSaveReportServiceError(self, validationError);
        return;
    }
    _finalURL = candidate;
}
- (NSArray *)finalURLs { return _finalURLs; }
- (void)setFinalURLs:(NSArray *)value
{
    PearsSaveStopScopedURLs(self);
    NSMutableArray *accepted = [NSMutableArray array];
    if ([value isKindOfClass:[NSArray class]]) {
        for (id item in value) {
            if (![item isKindOfClass:[NSURL class]])
                continue;
            NSURL *url = item;
            if (!url.isFileURL)
                continue;
            BOOL isOpenPanel = [self isKindOfClass:[NSOpenPanel class]];
            NSURL *selectedURL = url;
            if (isOpenPanel && [(NSOpenPanel *)self resolvesAliases])
                selectedURL = [url URLByResolvingSymlinksInPath] ?: url;
            BOOL isDirectory = selectedURL.hasDirectoryPath;
            if (isOpenPanel) {
                BOOL filesystemDirectory = NO;
                if ([[NSFileManager defaultManager]
                        fileExistsAtPath:selectedURL.path
                            isDirectory:&filesystemDirectory])
                    isDirectory = filesystemDirectory;
            }
            if (isOpenPanel && !isDirectory &&
                ![(NSOpenPanel *)self canChooseFiles])
                continue;
            if (isOpenPanel && isDirectory &&
                ![(NSOpenPanel *)self canChooseDirectories])
                continue;
            if (isOpenPanel && !isDirectory &&
                ![self _isAllowedExtension:selectedURL.pathExtension])
                continue;
            if (PearsSaveURLIsUsable(self, selectedURL, NULL)) {
                [accepted addObject:selectedURL];
                PearsSaveRetainScopedURL(self, selectedURL);
            }
        }
    }
    _finalURLs = [accepted copy];
}
- (BOOL)observingBridge { return _observingBridge; }
- (void)setObservingBridge:(BOOL)value { _observingBridge = value; }
- (BOOL)attachSandboxExtensionsToFinalURLDone { return _attachSandboxExtensionsToFinalURLDone; }
- (void)setAttachSandboxExtensionsToFinalURLDone:(BOOL)value { _attachSandboxExtensionsToFinalURLDone = value; }
- (BOOL)attachSandboxExtensionsToFinalURLsDone { return _attachSandboxExtensionsToFinalURLsDone; }
- (void)setAttachSandboxExtensionsToFinalURLsDone:(BOOL)value { _attachSandboxExtensionsToFinalURLsDone = value; }
- (long long)runMode { return _runMode; }
- (void)setRunMode:(long long)value { _runMode = value; }
- (BOOL)panelCompleted { return _panelCompleted; }
- (void)setPanelCompleted:(BOOL)value { _panelCompleted = value; }
- (BOOL)nsAppObservers { return _nsAppObservers; }
- (void)setNsAppObservers:(BOOL)value { _nsAppObservers = value; }
- (BOOL)didPrepareToRun { return _didPrepareToRun; }
- (void)setDidPrepareToRun:(BOOL)value { _didPrepareToRun = value; }
- (BOOL)didBeginServicePanel { return _didBeginServicePanel; }
- (void)setDidBeginServicePanel:(BOOL)value { _didBeginServicePanel = value; }
- (BOOL)becameAppModalWindow { return _becameAppModalWindow; }
- (void)setBecameAppModalWindow:(BOOL)value { _becameAppModalWindow = value; }
- (BOOL)panelIsNowUseless { return _panelIsNowUseless; }
- (void)setPanelIsNowUseless:(BOOL)value { _panelIsNowUseless = value; }
- (NSArray *)customActions { return _customActions; }
- (void)setCustomActions:(NSArray *)value { _customActions = [value copy] ?: @[]; }
- (NSURL *)URL { return _finalURL; }
- (NSString *)identifier { return PearsSaveGet(self, &PearsSaveIdentifierKey); }
- (void)setIdentifier:(NSString *)value { PearsSaveSet(self, &PearsSaveIdentifierKey, value, YES); }
- (NSURL *)directoryURL { return PearsSaveGet(self, &PearsSaveDirectoryURLKey); }
- (void)setDirectoryURL:(NSURL *)value
{
    if (value != nil && ![value isKindOfClass:[NSURL class]])
        return;

    NSURL *directoryURL = value;
    if (value.isFileURL && value.path.length != 0) {
        // Directory URLs are panel locations, not candidate filenames. Rebuild
        // file URLs with directory semantics so relative children resolve
        // correctly, and remove redundant "."/".." path components.
        NSURL *standardizedURL = [value standardizedURL];
        directoryURL = [NSURL fileURLWithPath:standardizedURL.path
                                  isDirectory:YES];
    }
    PearsSaveSet(self, &PearsSaveDirectoryURLKey, directoryURL, YES);
}
- (NSArray *)allowedContentTypes { return _allowedContentTypes; }
- (NSArray *)allowedFileTypes
{
    NSMutableArray *extensions = [NSMutableArray array];
    for (id type in _allowedContentTypes) {
        NSString *extension = PearsSavePreferredExtension(type);
        if (extension != nil)
            [extensions addObject:extension];
    }
    return extensions;
}
- (NSString *)requiredFileType
{
    return PearsSaveGet(self, &PearsSaveRequiredFileTypeKey);
}
- (void)setRequiredFileType:(NSString *)value
{
    if (value != nil && ![value isKindOfClass:[NSString class]])
        return;
    NSString *type = [value hasPrefix:@"."] ? [value substringFromIndex:1] :
                                              value;
    PearsSaveSet(self, &PearsSaveRequiredFileTypeKey, type, YES);
    if (type.length != 0) {
        id contentType = PearsSaveTypeForExtension(_allowedContentTypes, type);
        if (contentType != nil)
            _currentContentType = contentType;
    }
}
- (void)setAllowedFileTypes:(NSArray *)value
{
    if (value == nil) {
        self.allowedContentTypes = @[];
        return;
    }
    if (![value isKindOfClass:[NSArray class]])
        return;

    NSMutableArray *contentTypes = [NSMutableArray arrayWithCapacity:value.count];
    for (id item in value) {
        if (![item isKindOfClass:[NSString class]])
            continue;
        NSString *extension = [(NSString *)item stringByTrimmingCharactersInSet:
            [NSCharacterSet characterSetWithCharactersInString:@"."]];
        if (extension.length == 0)
            continue;
        UTType *type = [UTType typeWithFilenameExtension:extension];
        if (type != nil)
            [contentTypes addObject:type];
        else
            [contentTypes addObject:@{ @"preferredFilenameExtension": extension }];
    }
    self.allowedContentTypes = contentTypes;
}
- (void)setAllowedContentTypes:(NSArray *)value
{
    NSMutableArray *validTypes = [NSMutableArray array];
    if ([value isKindOfClass:[NSArray class]]) {
        for (id type in value) {
            if (PearsSaveIsContentType(type))
                [validTypes addObject:type];
        }
    }
    _allowedContentTypes = [validTypes copy];
    NSString *typedExtension =
        [[NSURL fileURLWithPath:self.nameFieldStringValue ?: @""] pathExtension];
    id matchingType = PearsSaveTypeForExtension(_allowedContentTypes,
                                                typedExtension);
    if (matchingType != nil) {
        _currentContentType = matchingType;
    } else if (_currentContentType == nil ||
               PearsSaveMatchingContentType(_allowedContentTypes,
                                            _currentContentType) == nil) {
        _currentContentType = [_allowedContentTypes count] == 0 ? nil :
            [_allowedContentTypes objectAtIndex:0];
    }
}
- (BOOL)allowsOtherFileTypes { return PearsSaveFlag(self, &PearsSaveAllowsOtherFileTypesKey); }
- (void)setAllowsOtherFileTypes:(BOOL)value { PearsSaveSetFlag(self, &PearsSaveAllowsOtherFileTypesKey, value); }
- (id)currentContentType { return _currentContentType; }
- (void)setCurrentContentType:(id)value
{
    if (value != nil && !PearsSaveIsContentType(value))
        return;
    if (value != nil && [_allowedContentTypes count] != 0) {
        id allowedType = PearsSaveMatchingContentType(_allowedContentTypes,
                                                      value);
        if (allowedType == nil)
            return;
        value = allowedType;
    }

    _currentContentType = [value copy];
    NSString *extension = PearsSavePreferredExtension(_currentContentType);
    NSString *name = self.nameFieldStringValue;
    if (extension.length == 0 || name.length == 0 || self.allowsOtherFileTypes)
        return;

    NSString *existing = [[NSURL fileURLWithPath:name] pathExtension];
    if ([existing caseInsensitiveCompare:extension] == NSOrderedSame ||
        PearsSaveTypeForExtension(_allowedContentTypes, existing) != nil)
        return;

    NSURL *nameURL = [NSURL fileURLWithPath:name];
    NSURL *baseURL = existing.length == 0 ? nameURL :
        [nameURL URLByDeletingPathExtension];
    self.nameFieldStringValue =
        [[baseURL URLByAppendingPathExtension:extension] lastPathComponent];
}
- (NSView *)accessoryView { return PearsSaveGet(self, &PearsSaveAccessoryViewKey); }
- (void)setAccessoryView:(NSView *)value
{
    if (value != nil && ![value isKindOfClass:[NSView class]])
        return;

    NSView *oldView = self.accessoryView;
    if (oldView == value)
        return;

    // Tahoe stores a retain-owned accessory view and replaces the adapter's
    // content when changed. Keep ownership independent of any transient panel
    // presentation state; a nil assignment explicitly releases the old view.
    PearsSaveSet(self, &PearsSaveAccessoryViewKey, value, NO);
    if (value != nil) {
        value.hidden = !self.isAccessoryViewDisclosed;
        NSSize size = value.frame.size;
        self.lastReportedAccessorySize = size;
    } else {
        self.lastReportedAccessorySize = NSMakeSize(0.0, 0.0);
    }
}
- (id<NSOpenSavePanelDelegate>)delegate { return _openSaveDelegate; }
- (void)setDelegate:(id<NSOpenSavePanelDelegate>)value { _openSaveDelegate = value; }
- (BOOL)isExpanded { return PearsSaveFlag(self, &PearsSaveExpandedKey); }
- (BOOL)isAccessoryViewDisclosed
{
    return PearsSaveFlag(self, &PearsSaveAccessoryViewDisclosedKey);
}
- (void)setAccessoryViewDisclosed:(BOOL)value
{
    PearsSaveSetFlag(self, &PearsSaveAccessoryViewDisclosedKey, value);
    NSView *view = self.accessoryView;
    if (view == nil)
        return;
    view.hidden = !value;
    [view setNeedsLayout:YES];
    [view invalidateIntrinsicContentSize];
    self.lastReportedAccessorySize = value ? view.fittingSize :
        NSMakeSize(0.0, 0.0);
}
- (BOOL)canCreateDirectories { return PearsSaveFlag(self, &PearsSaveCanCreateDirectoriesKey); }
- (void)setCanCreateDirectories:(BOOL)value { PearsSaveSetFlag(self, &PearsSaveCanCreateDirectoriesKey, value); }
- (BOOL)canSelectHiddenExtension { return PearsSaveFlag(self, &PearsSaveCanSelectHiddenExtensionKey); }
- (void)setCanSelectHiddenExtension:(BOOL)value { PearsSaveSetFlag(self, &PearsSaveCanSelectHiddenExtensionKey, value); }
- (BOOL)isExtensionHidden { return _extensionHiddenState != 0; }
- (void)setExtensionHidden:(BOOL)value
{
    _extensionHiddenState = value ? 1 : 0;
    PearsSaveApplyExtensionHidden(self);
}
- (BOOL)treatsFilePackagesAsDirectories { return PearsSaveFlag(self, &PearsSaveTreatsPackagesAsDirectoriesKey); }
- (void)setTreatsFilePackagesAsDirectories:(BOOL)value { PearsSaveSetFlag(self, &PearsSaveTreatsPackagesAsDirectoriesKey, value); }
- (NSString *)prompt { return PearsSaveGet(self, &PearsSavePromptKey); }
- (void)setPrompt:(NSString *)value { PearsSaveSet(self, &PearsSavePromptKey, value, YES); }
- (NSString *)nameFieldLabel { return PearsSaveGet(self, &PearsSaveNameFieldLabelKey); }
- (void)setNameFieldLabel:(NSString *)value { PearsSaveSet(self, &PearsSaveNameFieldLabelKey, value, YES); }
- (NSString *)nameFieldStringValue { return PearsSaveGet(self, &PearsSaveNameFieldStringKey); }
- (void)setNameFieldStringValue:(NSString *)value
{
    NSString *enteredName = value;
    id delegate = self.openSaveDelegate;
    SEL selector = sel_registerName(
        "panel:nameFieldStringValueForEntered:");
    if (enteredName != nil && delegate != nil &&
        [delegate respondsToSelector:selector]) {
        id (*transformName)(id, SEL, id, id) =
            (id (*)(id, SEL, id, id))objc_msgSend;
        id transformed = transformName(delegate, selector, self, enteredName);
        if ([transformed isKindOfClass:[NSString class]])
            enteredName = transformed;
    }

    NSString *name = [PearsSaveSanitizeFilename(enteredName) copy];
    NSString *extension = [[NSURL fileURLWithPath:name] pathExtension];
    id matchingType = PearsSaveTypeForExtension(_allowedContentTypes, extension);
    if (matchingType != nil)
        _currentContentType = matchingType;
    else if (extension.length != 0 && !self.allowsOtherFileTypes &&
             [_allowedContentTypes count] != 0)
        _currentContentType = nil;
    PearsSaveSet(self, &PearsSaveNameFieldStringKey, name, NO);
    // Reapply after name changes as the native field may be created lazily by
    // the service/UI adapter. The property remains authoritative if no control
    // has been installed yet.
    PearsSaveApplyExtensionHidden(self);
}
- (NSString *)message { return PearsSaveGet(self, &PearsSaveMessageKey); }
- (void)setMessage:(NSString *)value { PearsSaveSet(self, &PearsSaveMessageKey, value, YES); }
- (BOOL)showsHiddenFiles { return PearsSaveFlag(self, &PearsSaveShowsHiddenFilesKey); }
- (void)setShowsHiddenFiles:(BOOL)value { PearsSaveSetFlag(self, &PearsSaveShowsHiddenFilesKey, value); }
- (BOOL)showsTagField { return PearsSaveFlag(self, &PearsSaveShowsTagFieldKey); }
- (void)setShowsTagField:(BOOL)value { PearsSaveSetFlag(self, &PearsSaveShowsTagFieldKey, value); }
- (NSArray *)tagNames { return PearsSaveGet(self, &PearsSaveTagNamesKey) ?: @[]; }
- (void)setTagNames:(NSArray *)value { PearsSaveSet(self, &PearsSaveTagNamesKey, value ?: @[], YES); }
- (BOOL)showsContentTypes { return _showsContentTypes; }
- (void)setShowsContentTypes:(BOOL)value { _showsContentTypes = value; }

- (BOOL)_isAllowedExtension:(NSString *)extension
{
    NSString *required = self.requiredFileType;
    if (required.length != 0)
        return [extension caseInsensitiveCompare:required] == NSOrderedSame;
    if (extension.length == 0 || _allowedContentTypes.count == 0)
        return self.allowsOtherFileTypes || _allowedContentTypes.count == 0;
    return PearsSaveTypeForExtension(_allowedContentTypes, extension) != nil;
}

- (void)_updateCurrentContentType
{
    NSString *extension =
        [[NSURL fileURLWithPath:self.nameFieldStringValue ?: @""] pathExtension];
    id type = PearsSaveTypeForExtension(_allowedContentTypes, extension);
    if (type != nil)
        _currentContentType = type;
    else if (!self.allowsOtherFileTypes && _allowedContentTypes.count != 0)
        _currentContentType = nil;
    else if (_currentContentType == nil && _allowedContentTypes.count != 0)
        _currentContentType = _allowedContentTypes.firstObject;
}

- (void)_setShowsContentTypesExclusive:(BOOL)value
{
    PearsSaveSetFlag(self, &PearsSaveShowsContentTypesExclusiveKey, value);
}

- (NSArray *)URLs
{
    if (![self isKindOfClass:[NSOpenPanel class]])
        return self.finalURL == nil ? @[] : @[self.finalURL];
    NSOpenPanel *openPanel = (NSOpenPanel *)self;
    NSMutableArray *result = [NSMutableArray array];
    for (NSURL *url in self.finalURLs) {
        BOOL directory = url.hasDirectoryPath;
        if (directory ? !openPanel.canChooseDirectories : !openPanel.canChooseFiles)
            continue;
        if (!openPanel.allowsMultipleSelection && result.count != 0)
            break;
        [result addObject:url];
    }
    return result;
}

- (NSArray *)filenames
{
    NSMutableArray *result = [NSMutableArray array];
    for (NSURL *url in self.URLs)
        [result addObject:url.path.lastPathComponent ?: @""];
    return result;
}

- (NSInteger)runModal
{
    [self _prepareForReuse];
    self.runMode = 1;
    self.panelCompleted = NO;
    self.retainedSelf = self;
    objc_setAssociatedObject(self, &PearsSaveReturnCodeKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &PearsSaveModalRunningKey, @YES,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    NSApplication *application = [NSApplication sharedApplication];
    NSInteger result = 0;
    if ([application respondsToSelector:@selector(runModalForWindow:)]) {
        [self makeKeyAndOrderFront:nil];
        result = [application runModalForWindow:self];
    } else {
        [self makeKeyAndOrderFront:nil];
        NSNumber *completed = objc_getAssociatedObject(self,
                                                        &PearsSaveReturnCodeKey);
        result = completed == nil ? 0 : completed.integerValue;
    }
    objc_setAssociatedObject(self, &PearsSaveModalRunningKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    self.retainedSelf = nil;
    return result;
}

- (void)beginSheetModalForWindow:(id)window
               completionHandler:(void (^)(NSInteger result))handler
{
    [self _prepareForReuse];
    self.runMode = 2;
    self.panelCompleted = NO;
    self.retainedSelf = self;
    self.completionHandler = handler;
    objc_setAssociatedObject(self, &PearsSaveReturnCodeKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (window != nil && [window respondsToSelector:
        @selector(beginSheet:completionHandler:)]) {
        objc_setAssociatedObject(self, &PearsSaveSheetParentKey, window,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        SEL isKeySelector = sel_registerName("isKeyWindow");
        BOOL parentWasKey = [window respondsToSelector:isKeySelector] &&
            ((BOOL (*)(id, SEL))objc_msgSend)(window, isKeySelector);
        objc_setAssociatedObject(self, &PearsSaveSheetParentWasKeyKey,
                                 @(parentWasKey),
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        ((void (*)(id, SEL, id, id))objc_msgSend)(
            window, @selector(beginSheet:completionHandler:), self,
            ^(NSInteger response) {
                if (!self.panelCompleted)
                    PearsSaveComplete(self, response);
                self.retainedSelf = nil;
            });
    } else {
        // Resolve the private service proxy only when the runtime provides it.
        // Keep the callback ABI isolated here; older implementations retain
        // their zero-argument entry point below.
        SEL proxySelector = sel_registerName("serviceProxy");
        id proxy = [self respondsToSelector:proxySelector] ?
            ((id (*)(id, SEL))objc_msgSend)(self, proxySelector) : nil;
        SEL beginServiceWithCompletion =
            sel_registerName("beginServicePanelWithCompletionHandler:");
        SEL beginService = sel_registerName("beginServicePanel");
        if ([proxy respondsToSelector:beginServiceWithCompletion]) {
            id<PearsOpenSavePanelService> service = proxy;
            [service beginServicePanelWithCompletionHandler:
                ^(NSInteger result, NSError *error) {
                    PearsSaveReportServiceError(self, error);
                    PearsSaveComplete(self, error == nil ? result :
                                      PearsSavePanelCancel);
                    self.retainedSelf = nil;
                }];
        } else if ([self respondsToSelector:beginServiceWithCompletion]) {
            ((void (*)(id, SEL, id))objc_msgSend)(
                self, beginServiceWithCompletion, ^(NSInteger result) {
                    PearsSaveComplete(self, result);
                    self.retainedSelf = nil;
                });
        } else if ([self respondsToSelector:beginService]) {
            // Legacy implementations own their callback protocol. Offer a
            // standard result relay when they expose one, otherwise preserve
            // the method's historical zero-argument ABI.
            ((void (*)(id, SEL))objc_msgSend)(self, beginService);
        } else {
            // Headless callers cannot interact with a displayed panel. Finish
            // deterministically rather than retaining an unreachable sheet.
            PearsSaveComplete(self, PearsSavePanelCancel);
            self.retainedSelf = nil;
        }
    }
}

- (void)_prepareForReuse
{
    PearsSaveStopScopedURLs(self);
    if (self.panelCompleted)
        self.panelCompleted = NO;
    self.finalURL = nil;
    self.finalURLs = @[];
    self.didPrepareToRun = YES;
    self.didBeginServicePanel = YES;
    self.panelIsNowUseless = NO;
    objc_setAssociatedObject(self, &PearsSaveSheetParentKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &PearsSaveSheetParentWasKeyKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (void)ok:(id)sender
{
    (void)sender;
    NSURL *candidate = self.finalURL;
    if ([self isKindOfClass:[NSOpenPanel class]]) {
        NSArray *urls = [(NSOpenPanel *)self URLs];
        candidate = urls.firstObject;
        if (urls.count == 0)
            return;
    } else if (candidate == nil && self.nameFieldStringValue.length != 0) {
        NSURL *directory = self.directoryURL;
        if (directory == nil)
            directory = [NSURL fileURLWithPath:@"." isDirectory:YES];
        candidate = [directory URLByAppendingPathComponent:
            self.nameFieldStringValue];
        self.finalURL = candidate;
        candidate = self.finalURL;
    }
    if (candidate == nil || !candidate.isFileURL)
        return;
    if (![self isKindOfClass:[NSOpenPanel class]] &&
        ![self _isAllowedExtension:candidate.pathExtension])
        return;
    if ([self isKindOfClass:[NSOpenPanel class]] &&
        [(NSOpenPanel *)self resolvesAliases]) {
        NSURL *resolved = [candidate URLByResolvingSymlinksInPath];
        if (resolved != nil)
            candidate = resolved;
    }
    if (!PearsSaveURLIsUsable(self, candidate, NULL))
        return;
    PearsSaveStopScopedURLs(self);
    if ([self isKindOfClass:[NSOpenPanel class]]) {
        for (NSURL *selectedURL in [(NSOpenPanel *)self URLs])
            PearsSaveRetainScopedURL(self, selectedURL);
    } else {
        PearsSaveRetainScopedURL(self, candidate);
    }
    if (![self isKindOfClass:[NSOpenPanel class]] &&
        [[NSFileManager defaultManager] fileExistsAtPath:candidate.path]) {
        NSAlert *alert = [[NSAlert alloc] init];
        alert.messageText = @"A file with this name already exists.";
        alert.informativeText = @"Do you want to replace it?";
        [alert addButtonWithTitle:@"Cancel"];
        [alert addButtonWithTitle:@"Replace"];
        if (self.runMode == 2) {
            [alert beginSheetModalForWindow:self completionHandler:
                ^(long long response) {
                    if (response == NSAlertSecondButtonReturn)
                        PearsSaveComplete(self, PearsSavePanelOK);
                    else
                        PearsSaveStopScopedURLs(self);
                }];
            return;
        }
        if ([alert runModal] != NSAlertSecondButtonReturn) {
            PearsSaveStopScopedURLs(self);
            return;
        }
    }
    PearsSaveComplete(self, PearsSavePanelOK);
}

- (void)cancel:(id)sender
{
    (void)sender;
    SEL proxySelector = sel_registerName("serviceProxy");
    id proxy = [self respondsToSelector:proxySelector] ?
        ((id (*)(id, SEL))objc_msgSend)(self, proxySelector) : nil;
    SEL cancelService = sel_registerName("cancelServicePanel");
    if (self.runMode == 2 && [proxy respondsToSelector:cancelService])
        ((void (*)(id, SEL))objc_msgSend)(proxy, cancelService);
    self.finalURL = nil;
    self.finalURLs = @[];
    PearsSaveComplete(self, PearsSavePanelCancel);
}

- (void)newFolder:(id)sender
{
    (void)sender;
    if (!self.canCreateDirectories)
        return;

    NSURL *directory = self.directoryURL;
    if (directory == nil)
        directory = [NSURL fileURLWithPath:@"." isDirectory:YES];
    if (!directory.isFileURL)
        return;

    NSFileManager *fileManager = [NSFileManager defaultManager];
    BOOL isDirectory = NO;
    if (![fileManager fileExistsAtPath:directory.path isDirectory:&isDirectory] ||
        !isDirectory)
        return;

    NSUInteger count = [objc_getAssociatedObject(self,
        &PearsSaveNewFolderCountKey) unsignedIntegerValue];
    NSString *baseName = @"New Folder";
    NSString *folderName = baseName;
    NSURL *folderURL = [directory URLByAppendingPathComponent:folderName
                                                  isDirectory:YES];
    while ([fileManager fileExistsAtPath:folderURL.path]) {
        count++;
        folderName = [NSString stringWithFormat:@"%@ %lu", baseName,
                      (unsigned long)count];
        folderURL = [directory URLByAppendingPathComponent:folderName
                                               isDirectory:YES];
    }
    NSError *error = nil;
    if (![fileManager createDirectoryAtURL:folderURL
               withIntermediateDirectories:NO
                                attributes:@{}
                                     error:&error])
        return;
    objc_setAssociatedObject(self, &PearsSaveNewFolderCountKey, @(count),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if ([self isKindOfClass:[NSOpenPanel class]]) {
        self.directoryURL = folderURL;
        self.nameFieldStringValue = @"";
    } else {
        self.nameFieldStringValue = folderName;
    }
}

@end
