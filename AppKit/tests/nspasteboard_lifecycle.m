// SPDX-License-Identifier: MIT
// Cross-object lifecycle fixture for persistent pasteboard values and promises.
#import <AppKit/NSPasteboard.h>
#import <AppKit/NSPasteboardItem.h>
#import <sys/wait.h>
#import <unistd.h>

@interface NSPasteboardLifecycleProvider : NSObject
@property (nonatomic) NSUInteger calls;
- (void)pasteboard:(NSPasteboard *)pasteboard item:(NSPasteboardItem *)item
 provideDataForType:(NSString *)type;
@end

@implementation NSPasteboardLifecycleProvider
- (void)pasteboard:(NSPasteboard *)pasteboard item:(NSPasteboardItem *)item
 provideDataForType:(NSString *)type
{
    (void)pasteboard;
    self.calls++;
    [item setString:@"fulfilled" forType:type];
}
@end

int main(void)
{
    NSString *name = @"NSPasteboardLifecycleFixture";
    NSPasteboard *writer = [NSPasteboard pasteboardWithName:name];
    if (writer == nil)
        return 1;
    NSPasteboardItem *item = [[NSPasteboardItem alloc] init];
    NSPasteboardLifecycleProvider *provider =
        [[NSPasteboardLifecycleProvider alloc] init];
    if (![item setDataProvider:provider forTypes:@[@"public.lifecycle-promise"]] ||
        ![writer writeObjects:@[item]] || provider.calls != 0)
        return 2;
    // Providers are intentionally process-local; materialize before another
    // pasteboard object/process can read this promised type.
    if (![[item stringForType:@"public.lifecycle-promise"] isEqualToString:@"fulfilled"] ||
        provider.calls != 1)
        return 3;
    NSPasteboard *reopened = [NSPasteboard pasteboardWithName:name];
    if (reopened == nil ||
        ![[reopened stringForType:@"public.lifecycle-promise"] isEqualToString:@"fulfilled"])
        return 4;
    pid_t child = fork();
    if (child < 0)
        return 5;
    if (child == 0) {
        NSPasteboard *childBoard = [NSPasteboard pasteboardWithName:name];
        BOOL readSucceeded = childBoard != nil &&
            [[childBoard stringForType:@"public.lifecycle-promise"]
                isEqualToString:@"fulfilled"];
        _exit(readSucceeded ? 0 : 6);
    }
    int status = 0;
    if (waitpid(child, &status, 0) != child || !WIFEXITED(status) ||
        WEXITSTATUS(status) != 0)
        return 7;
    [writer releaseGlobally];
    return 0;
}
