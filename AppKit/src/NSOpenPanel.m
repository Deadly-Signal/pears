// SPDX-License-Identifier: MIT
#import <AppKit/NSOpenPanel.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSFileManager.h>
#import <Foundation/NSURL.h>
#import <Foundation/NSString.h>
#import <Foundation/NSArray.h>
#import <objc/message.h>
#import <objc/runtime.h>

extern id objc_msgSendSuper2(struct objc_super *superInfo, SEL selector);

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
