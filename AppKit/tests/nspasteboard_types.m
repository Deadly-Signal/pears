// SPDX-License-Identifier: MIT
// Verify type order, data conversions, and safe owner-backed reads.
#import <AppKit/NSPasteboard.h>
#import <Foundation/NSPropertyListSerialization.h>

int main(void)
{
    NSPasteboard *board = [NSPasteboard pasteboardWithName:@"NSPasteboardTypesTest"];
    if (board == nil)
        return 1;
    [board declareTypes:@[@"public.first", @"public.second"] owner:nil];
    if (![board.types isEqual:@[@"public.first", @"public.second"]])
        return 2;
    NSData *utf8 = [@"hello" dataUsingEncoding:4];
    if (![board setData:utf8 forType:@"public.utf8-plain-text"] ||
        ![[board stringForType:@"public.utf8-plain-text"] isEqualToString:@"hello"])
        return 3;
    NSArray *plist = @[@"one", @"two"];
    if (![board setPropertyList:plist forType:@"public.test-plist"])
        return 4;
    NSData *encoded = [board dataForType:@"public.test-plist"];
    NSPropertyListFormat format = NSPropertyListOpenStepFormat;
    if (![[NSPropertyListSerialization propertyListWithData:encoded
        options:NSPropertyListImmutable format:&format error:NULL] isEqual:plist])
        return 5;
    long long generation = board.changeCount;
    if ([board addTypes:@[@"public.third", @"public.second"] owner:nil] != generation + 1 ||
        ![[board.types lastObject] isEqualToString:@"public.third"])
        return 6;
    [board clearContents];
    if ([board.types count] != 0 || [board dataForType:@"public.test-plist"] != nil)
        return 7;
    [board releaseGlobally];
    return 0;
}
