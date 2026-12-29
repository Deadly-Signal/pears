// SPDX-License-Identifier: MIT
#import <AppKit/NSOpenPanel.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSURL.h>
#import <objc/runtime.h>

static char PearsOpenResolvesAliasesKey;
static char PearsOpenCanChooseDirectoriesKey;
static char PearsOpenAllowsMultipleSelectionKey;
static char PearsOpenCanChooseFilesKey;
static char PearsOpenCanResolveConflictsKey;
static char PearsOpenCanDownloadContentsKey;
static char PearsOpenAccessoryDisclosedKey;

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
- (BOOL)isAccessoryViewDisclosed { return PearsOpenFlag(self, &PearsOpenAccessoryDisclosedKey); }
- (void)setAccessoryViewDisclosed:(BOOL)value { PearsOpenSetFlag(self, &PearsOpenAccessoryDisclosedKey, value); }
- (NSArray *)URLs { return self.finalURLs ?: @[]; }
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

@end
