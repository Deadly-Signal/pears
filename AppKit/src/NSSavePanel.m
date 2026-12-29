// SPDX-License-Identifier: MIT
#import <AppKit/NSSavePanel.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSURL.h>
#import <objc/runtime.h>

static char PearsSaveContentTypeNamesKey;
static char PearsSaveDirectoryURLKey;
static char PearsSaveAllowsOtherFileTypesKey;
static char PearsSaveAccessoryViewKey;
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
- (NSString *)currentExtension { return nil; }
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
- (id)openSaveDelegate { return _openSaveDelegate; }
- (void)setOpenSaveDelegate:(id)value { _openSaveDelegate = value; }
- (NSSavePanel *)retainedSelf { return _retainedSelf; }
- (void)setRetainedSelf:(NSSavePanel *)value { _retainedSelf = value; }
- (NSURL *)finalURL { return _finalURL; }
- (void)setFinalURL:(NSURL *)value { _finalURL = value; }
- (NSArray *)finalURLs { return _finalURLs; }
- (void)setFinalURLs:(NSArray *)value { _finalURLs = [value copy] ?: @[]; }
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
- (void)setDirectoryURL:(NSURL *)value { PearsSaveSet(self, &PearsSaveDirectoryURLKey, value, YES); }
- (NSArray *)allowedContentTypes { return _allowedContentTypes; }
- (void)setAllowedContentTypes:(NSArray *)value { _allowedContentTypes = [value copy] ?: @[]; }
- (BOOL)allowsOtherFileTypes { return PearsSaveFlag(self, &PearsSaveAllowsOtherFileTypesKey); }
- (void)setAllowsOtherFileTypes:(BOOL)value { PearsSaveSetFlag(self, &PearsSaveAllowsOtherFileTypesKey, value); }
- (id)currentContentType { return _currentContentType; }
- (void)setCurrentContentType:(id)value { _currentContentType = [value copy]; }
- (NSView *)accessoryView { return PearsSaveGet(self, &PearsSaveAccessoryViewKey); }
- (void)setAccessoryView:(NSView *)value { PearsSaveSet(self, &PearsSaveAccessoryViewKey, value, NO); }
- (id)delegate { return _openSaveDelegate; }
- (void)setDelegate:(id)value { _openSaveDelegate = value; }
- (BOOL)isExpanded { return PearsSaveFlag(self, &PearsSaveExpandedKey); }
- (BOOL)canCreateDirectories { return PearsSaveFlag(self, &PearsSaveCanCreateDirectoriesKey); }
- (void)setCanCreateDirectories:(BOOL)value { PearsSaveSetFlag(self, &PearsSaveCanCreateDirectoriesKey, value); }
- (BOOL)canSelectHiddenExtension { return PearsSaveFlag(self, &PearsSaveCanSelectHiddenExtensionKey); }
- (void)setCanSelectHiddenExtension:(BOOL)value { PearsSaveSetFlag(self, &PearsSaveCanSelectHiddenExtensionKey, value); }
- (BOOL)isExtensionHidden { return _extensionHiddenState != 0; }
- (void)setExtensionHidden:(BOOL)value { _extensionHiddenState = value ? 1 : 0; }
- (BOOL)treatsFilePackagesAsDirectories { return PearsSaveFlag(self, &PearsSaveTreatsPackagesAsDirectoriesKey); }
- (void)setTreatsFilePackagesAsDirectories:(BOOL)value { PearsSaveSetFlag(self, &PearsSaveTreatsPackagesAsDirectoriesKey, value); }
- (NSString *)prompt { return PearsSaveGet(self, &PearsSavePromptKey); }
- (void)setPrompt:(NSString *)value { PearsSaveSet(self, &PearsSavePromptKey, value, YES); }
- (NSString *)nameFieldLabel { return PearsSaveGet(self, &PearsSaveNameFieldLabelKey); }
- (void)setNameFieldLabel:(NSString *)value { PearsSaveSet(self, &PearsSaveNameFieldLabelKey, value, YES); }
- (NSString *)nameFieldStringValue { return PearsSaveGet(self, &PearsSaveNameFieldStringKey); }
- (void)setNameFieldStringValue:(NSString *)value { PearsSaveSet(self, &PearsSaveNameFieldStringKey, value, YES); }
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

- (NSInteger)runModal
{
    // TODO: Present and run the open/save service panel instead of cancelling.
    return 0;
}

- (void)beginSheetModalForWindow:(id)window
               completionHandler:(void (^)(NSInteger result))handler
{
    (void)window;
    // TODO: Attach a real panel sheet and deliver its user-selected result.
    if (handler != nil)
        handler(0);
}

@end
