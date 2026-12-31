// SPDX-License-Identifier: MIT
#import <AppKit/NSServicesMenuHandler.h>
#import <AppKit/NSMenu.h>
#import <AppKit/NSMenuItem.h>
#import <AppKit/NSPasteboard.h>
#import <AppKit/NSServiceMaster.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSString.h>
#import <objc/message.h>
#import <objc/runtime.h>

static char NSServicesSendTypesKey;
static char NSServicesReturnTypesKey;

@implementation NSServicesMenuHandler
+ (void)registerServicesMenuSendTypes:(NSArray *)sendTypes returnTypes:(NSArray *)returnTypes
{
    objc_setAssociatedObject(self, &NSServicesSendTypesKey, [sendTypes copy], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &NSServicesReturnTypesKey, [returnTypes copy], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
+ (signed char)_performServiceFromDictionary:(NSDictionary *)dictionary withPasteboard:(NSPasteboard *)pasteboard
{
    if (![dictionary isKindOfClass:[NSDictionary class]] || pasteboard == nil) return 0;
    id entry = [dictionary objectForKey:@"NSMenuItem"];
    return entry == nil ? 0 : [self _performServiceFromEntry:entry withPasteboard:pasteboard withRequestor:nil withInvocationSourceType:0];
}
+ (signed char)_performServiceFromEntry:(id)entry withPasteboard:(NSPasteboard *)pasteboard withRequestor:(id)requestor withInvocationSourceType:(unsigned long long)type
{
    if (entry == nil || pasteboard == nil) return 0;
    return [self _performServiceWithoutAlternatesFromEntry:entry withPasteboard:pasteboard withRequestor:requestor withInvocationSourceType:type];
}
+ (signed char)_performServiceWithoutAlternatesFromEntry:(id)entry withPasteboard:(NSPasteboard *)pasteboard withRequestor:(id)requestor withInvocationSourceType:(unsigned long long)type
{
    (void)type;
    if (entry == nil || pasteboard == nil) return 0;
    id descriptor = entry;
    if ([entry respondsToSelector:@selector(representedObject)])
        descriptor = [entry representedObject];
    if (![descriptor isKindOfClass:[NSDictionary class]])
        return 0;
    id message = [descriptor objectForKey:@"NSMessage"];
    id sendTypes = [descriptor objectForKey:@"NSSendTypes"];
    if (![message isKindOfClass:[NSString class]])
        message = [descriptor objectForKey:@"message"];
    if (![sendTypes isKindOfClass:[NSArray class]])
        sendTypes = [descriptor objectForKey:@"sendPasteboardTypes"];
    if (![message isKindOfClass:[NSString class]] || [message length] == 0 ||
        ![sendTypes isKindOfClass:[NSArray class]] || [sendTypes count] == 0 ||
        [pasteboard availableTypeFromArray:sendTypes] == nil)
        return 0;
    id path = [descriptor objectForKey:@"NSServicePath"];
    if (![path isKindOfClass:[NSString class]])
        path = [descriptor objectForKey:@"servicePath"];
    id service = path == nil ? nil : [[NSServiceMaster sharedServiceMaster] objectForServicePath:path];
    if (service == nil) {
        id appIdentifier = [descriptor objectForKey:@"NSBundleIdentifier"];
        if (![appIdentifier isKindOfClass:[NSString class]])
            appIdentifier = [descriptor objectForKey:@"bundleIdentifier"];
        if ([appIdentifier isKindOfClass:[NSString class]])
            service = [NSServiceMaster copyServiceForAppIdentifier:appIdentifier messageName:message];
    }
    if (service != nil) {
        id result = [NSServiceMaster internalRunService:service pboard:pasteboard
                                           requestingApp:requestor flags:type cancelledHint:NULL];
        SEL boolSelector = @selector(boolValue);
        if ([result respondsToSelector:boolSelector]) {
            signed char (*getBool)(id, SEL) = (signed char (*)(id, SEL))objc_msgSend;
            return getBool(result, boolSelector);
        }
        return result != nil;
    }
    // TODO: Dispatch paths absent from the process-local registry over service IPC.
    return 0;
}
+ (void)_configureServicesMenu:(NSMenu *)menu
{
    (void)menu;
    // TODO: Query the system services registry; this target has no registry client.
}
+ (signed char)worksWhenModal { return 0; }
+ (signed char)attemptRecoveryFromError:(id)error optionIndex:(unsigned long long)index
{
    (void)error; (void)index;
    return 0;
}
@end
