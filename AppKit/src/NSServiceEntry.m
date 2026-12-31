// SPDX-License-Identifier: MIT
#import <AppKit/NSServiceEntry.h>
#import <Foundation/NSKeyValueCoding.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSCharacterSet.h>
#import <Foundation/NSUUID.h>
#import <objc/runtime.h>

@implementation _NSServiceEntry
- (NSString *)title { return menuItemTitle ?: originalTitle ?: @""; }
- (NSString *)localizedTitle { return localizedTitleWithoutSubstitutions ?: self.title; }
- (NSString *)bundlePath { return bundlePath ?: @""; }
- (NSString *)bundleIdentifier { return bundleIdentifier ?: @""; }
- (NSSet *)presentationModes { return _presentationModes ?: _defaultPresentationModes ?: [NSSet set]; }
- (void)setPresentationModes:(NSSet *)modes { _presentationModes = [modes copy]; }
- (NSKeyboardShortcut *)keyboardShortcut { return keyboardShortcut ?: defaultKeyboardShortcut; }
- (void)setKeyboardShortcut:(NSKeyboardShortcut *)shortcut { keyboardShortcut = [shortcut copy]; }
- (NSArray *)sendFileTypes { return sendFileTypes ?: @[]; }
- (NSArray *)returnTypes { return returnTypes ?: @[]; }
- (NSArray *)combinedSendTypes {
    NSMutableArray *types = [NSMutableArray array];
    if (sendPasteboardTypes != nil) [types addObjectsFromArray:sendPasteboardTypes];
    if (sendFileTypes != nil) [types addObjectsFromArray:sendFileTypes];
    return [types copy];
}
- (NSString *)qualifiedServiceMessage {
    if (![message isKindOfClass:[NSString class]]) return @"";
    NSString *qualified = [message stringByTrimmingCharactersInSet:
        [NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (qualified.length == 0) return @"";
    NSCharacterSet *invalid = [NSCharacterSet characterSetWithCharactersInString:@"."];
    if ([qualified rangeOfCharacterFromSet:invalid].location != NSNotFound) return @"";
    return qualified;
}
- (NSString *)keyEquivalent { return self.keyboardShortcut.keyEquivalent ?: @""; }
- (void)setKeyEquivalent:(NSString *)value {
    if (value.length == 0) keyboardShortcut = nil;
    else if ([keyboardShortcut respondsToSelector:@selector(setKeyEquivalent:)])
        [keyboardShortcut setValue:[value copy] forKey:@"keyEquivalent"];
}
- (BOOL)isWorkflow { return _flags.isWorkflow != 0; }
- (BOOL)isRestricted { return _flags.restricted != 0; }
- (BOOL)isAvailableInContextMenu { return objc_getAssociatedObject(self, @selector(isAvailableInContextMenu)) != nil ? [objc_getAssociatedObject(self, @selector(isAvailableInContextMenu)) boolValue] : YES; }
- (void)setIsAvailableInContextMenu:(BOOL)value { objc_setAssociatedObject(self, @selector(isAvailableInContextMenu), @(value), OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (BOOL)isAvailableInServicesMenu { return objc_getAssociatedObject(self, @selector(isAvailableInServicesMenu)) != nil ? [objc_getAssociatedObject(self, @selector(isAvailableInServicesMenu)) boolValue] : YES; }
- (void)setIsAvailableInServicesMenu:(BOOL)value { objc_setAssociatedObject(self, @selector(isAvailableInServicesMenu), @(value), OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (id)copyWithZone:(NSZone *)zone {
    (void)zone;
    _NSServiceEntry *copy = [[self class] new];
    copy->menuItemTitle = [menuItemTitle copy]; copy->bundleIdentifier = [bundleIdentifier copy];
    copy->bundlePath = [bundlePath copy]; copy->originalTitle = [originalTitle copy];
    copy->sendFileTypes = [sendFileTypes copy]; copy->sendPasteboardTypes = [sendPasteboardTypes copy];
    copy->returnTypes = [returnTypes copy]; copy->message = [message copy]; copy->uuid[0] = uuid[0];
    copy->_flags = _flags; copy->_presentationModes = [_presentationModes copy];
    copy->keyboardShortcut = [keyboardShortcut copy];
    return copy;
}
@end
