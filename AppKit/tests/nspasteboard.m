// SPDX-License-Identifier: MIT
// Exercise the bounded in-process pasteboard state model.
#import <AppKit/NSPasteboard.h>
#import <AppKit/NSPasteboardItem.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSPropertyListSerialization.h>

@interface NSPasteboardReadableTestObject : NSObject
+ (NSArray *)readableTypesForPasteboard:(NSPasteboard *)pasteboard;
@end

@implementation NSPasteboardReadableTestObject
+ (NSArray *)readableTypesForPasteboard:(NSPasteboard *)pasteboard
{
    (void)pasteboard;
    return @[@"public.readable-test"];
}
@end

@interface NSPasteboardTestOwner : NSObject
@property (nonatomic) NSUInteger requests;
- (void)pasteboard:(NSPasteboard *)pasteboard provideDataForType:(NSString *)type;
@end

@implementation NSPasteboardTestOwner
- (void)pasteboard:(NSPasteboard *)pasteboard provideDataForType:(NSString *)type
{
    self.requests++;
    [pasteboard setData:[@"provided" dataUsingEncoding:4] forType:type];
}
@end

@interface NSPasteboardItemTestProvider : NSObject
@property (nonatomic) NSUInteger requests;
- (void)pasteboard:(NSPasteboard *)pasteboard
              item:(NSPasteboardItem *)item
 provideDataForType:(NSString *)type;
@end

@implementation NSPasteboardItemTestProvider
- (void)pasteboard:(NSPasteboard *)pasteboard
              item:(NSPasteboardItem *)item
 provideDataForType:(NSString *)type
{
    (void)pasteboard;
    self.requests++;
    [item setString:@"item promised" forType:type];
}
@end

int main(void)
{
    NSPasteboard *pasteboard = [NSPasteboard pasteboardWithName:@"NSPasteboardTest"];
    if (pasteboard == nil || pasteboard != [NSPasteboard pasteboardWithName:@"NSPasteboardTest"])
        return 1;
    if ([NSPasteboard generalPasteboard] != [NSPasteboard generalPasteboard])
        return 7;
    long long initialCount = pasteboard.changeCount;
    if ([pasteboard declareTypes:@[@"public.utf8-plain-text"] owner:nil] != initialCount + 1)
        return 2;
    if (![pasteboard setString:@"local value" forType:@"public.utf8-plain-text"])
        return 3;
    if (![[pasteboard stringForType:@"public.utf8-plain-text"] isEqualToString:@"local value"])
        return 4;
    NSData *textData = [pasteboard dataForType:@"public.utf8-plain-text"];
    if (textData == nil ||
        ![[[NSString alloc] initWithData:textData encoding:4]
            isEqualToString:@"local value"])
        return 28;
    if ([pasteboard stringForType:@"public.missing"] != nil ||
        [pasteboard stringForType:nil] != nil)
        return 22;
    if ([pasteboard canReadObjectForClasses:@[NSPasteboardReadableTestObject.class]
                                    options:nil])
        return 25;
    if ([pasteboard canReadObjectForClasses:@[] options:nil] ||
        [pasteboard canReadObjectForClasses:nil options:nil])
        return 26;
    if (![pasteboard setString:@"readable" forType:@"public.readable-test"] ||
        ![pasteboard canReadObjectForClasses:@[NSPasteboardReadableTestObject.class]
                                     options:nil])
        return 27;
    if (![pasteboard setPropertyList:@[@"entry"] forType:@"public.test-list"])
        return 8;
    if (![[pasteboard propertyListForType:@"public.test-list"] isEqual:@[@"entry"]])
        return 9;
    NSData *propertyListData = [pasteboard dataForType:@"public.test-list"];
    NSPropertyListFormat propertyListFormat = NSPropertyListOpenStepFormat;
    if (propertyListData == nil ||
        ![[NSPropertyListSerialization propertyListWithData:propertyListData
                                                    options:NSPropertyListImmutable
                                                     format:&propertyListFormat
                                                      error:NULL] isEqual:@[@"entry"]])
        return 29;
    if ([pasteboard setPropertyList:[[NSObject alloc] init]
                            forType:@"public.invalid-property-list"])
        return 30;
    if ([pasteboard propertyListForType:@"public.utf8-plain-text"] != nil ||
        [pasteboard propertyListForType:nil] != nil)
        return 23;
    if (![[pasteboard availableTypeFromArray:@[@"public.missing", @"public.test-list"]]
        isEqualToString:@"public.test-list"])
        return 10;
    if ([pasteboard.types count] != 2)
        return 5;
    long long beforeAdd = pasteboard.changeCount;
    if ([pasteboard addTypes:@[@"public.test-list", @"public.test-data",
                               @"public.test-data", @42] owner:nil] != beforeAdd + 1)
        return 11;
    if ([pasteboard.types count] != 3 ||
        ![[pasteboard availableTypeFromArray:@[@"public.test-data"]]
            isEqualToString:@"public.test-data"])
        return 12;
    if ([pasteboard addTypes:@[@"public.test-data"] owner:nil] != beforeAdd + 1)
        return 13;
    if (![[pasteboard propertyListForType:@"public.test-list"] isEqual:@[@"entry"]])
        return 14;
    if ([pasteboard declareTypes:@[@"public.replacement"] owner:nil] != beforeAdd + 2 ||
        [pasteboard.types count] != 1 ||
        [pasteboard propertyListForType:@"public.test-list"] != nil)
        return 15;
    long long beforeClear = pasteboard.changeCount;
    if ([pasteboard clearContents] != beforeClear + 1 || [pasteboard.types count] != 0)
        return 6;

    NSPasteboard *released = [NSPasteboard pasteboardWithName:@"NSPasteboardReleaseTest"];
    [released releaseGlobally];
    NSPasteboard *reopened = [NSPasteboard pasteboardWithName:@"NSPasteboardReleaseTest"];
    if (reopened == nil || reopened == released || [reopened.types count] != 0)
        return 16;

    id owner = [[NSObject alloc] init];
    long long beforeOwnerDeclare = reopened.changeCount;
    if ([reopened declareTypes:@[@"public.owner-a", @"public.owner-b"] owner:owner] !=
        beforeOwnerDeclare + 1)
        return 17;
    long long beforeOwnerAdd = reopened.changeCount;
    if ([reopened addTypes:@[@"public.owner-c"] owner:owner] != beforeOwnerAdd + 1)
        return 18;
    NSPasteboardTestOwner *provider = [[NSPasteboardTestOwner alloc] init];
    if ([reopened declareTypes:@[@"public.promised"] owner:provider] !=
        beforeOwnerAdd + 2)
        return 19;
    if (![[[NSString alloc] initWithData:[reopened dataForType:@"public.promised"]
                                  encoding:4] isEqualToString:@"provided"] ||
        provider.requests != 1)
        return 20;
    if ([reopened dataForType:@"public.promised"] == nil || provider.requests != 1)
        return 21;
    if ([reopened propertyListForType:@"public.promised"] == nil ||
        provider.requests != 1)
        return 24;
    NSPasteboardItem *item = [[NSPasteboardItem alloc] init];
    if (![item setString:@"item text" forType:@"public.item-text"] ||
        ![[item stringForType:@"public.item-text"] isEqualToString:@"item text"] ||
        ![reopened writeObjects:@[item]] ||
        reopened.pasteboardItems.count != 1 ||
        ![[reopened stringForType:@"public.item-text"] isEqualToString:@"item text"])
        return 31;
    NSPasteboardItem *promisedItem = [[NSPasteboardItem alloc] init];
    NSPasteboardItemTestProvider *itemProvider =
        [[NSPasteboardItemTestProvider alloc] init];
    if (![promisedItem setDataProvider:itemProvider
                               forTypes:@[@"public.item-promised"]] ||
        ![promisedItem.types containsObject:@"public.item-promised"] ||
        ![[promisedItem stringForType:@"public.item-promised"]
            isEqualToString:@"item promised"] || itemProvider.requests != 1)
        return 32;
    if (![[promisedItem dataForType:@"public.item-promised"]
            isKindOfClass:[NSData class]] ||
        [promisedItem dataForType:@"public.item-promised"] == nil)
        return 33;
    NSPasteboardItem *lazyItem = [[NSPasteboardItem alloc] init];
    NSPasteboardItemTestProvider *lazyProvider =
        [[NSPasteboardItemTestProvider alloc] init];
    if (![lazyItem setDataProvider:lazyProvider
                           forTypes:@[@"public.lazy-promise"]] ||
        ![reopened writeObjects:@[lazyItem]] || lazyProvider.requests != 0 ||
        ![[reopened stringForType:@"public.lazy-promise"]
            isEqualToString:@"item promised"] || lazyProvider.requests != 1)
        return 34;
    return 0;
}
