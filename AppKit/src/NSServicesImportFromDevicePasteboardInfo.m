// SPDX-License-Identifier: MIT
#import <AppKit/NSServicesImportFromDevicePasteboardInfo.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSString.h>
#import <objc/runtime.h>

static char NSServicesImportNameKey;
static NSString * const NSServicesImportType = @"com.apple.pasteboard.import-from-device";

@implementation NSServicesImportFromDevicePasteboardInfo
+ (NSArray *)readableTypesForPasteboard:(id)pasteboard
{
    (void)pasteboard;
    return [NSArray arrayWithObject:NSServicesImportType];
}
+ (unsigned long long)readingOptionsForType:(id)type pasteboard:(id)pasteboard
{
    (void)pasteboard;
    if (![type isKindOfClass:[NSString class]] || ![type isEqual:NSServicesImportType])
        return 0;
    return 0;
}
- (id)initWithPasteboardPropertyList:(id)list ofType:(NSString *)type
{
    if ((self = [super init])) {
        if ([type isKindOfClass:[NSString class]] && [type isEqual:NSServicesImportType] &&
            [list isKindOfClass:[NSDictionary class]]) {
            id name = [list objectForKey:@"localizedItemName"];
            if ([name isKindOfClass:[NSString class]])
                objc_setAssociatedObject(self, &NSServicesImportNameKey, [name copy], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
    }
    return self;
}
- (NSString *)localizedItemName { return objc_getAssociatedObject(self, &NSServicesImportNameKey); }
@end
