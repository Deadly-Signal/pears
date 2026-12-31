// SPDX-License-Identifier: MIT
#import <AppKit/NSMenuContext.h>
#import <AppKit/NSPasteboard.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSCharacterSet.h>

@implementation _NSMenuContext
- (instancetype)init {
    if ((self = [super init])) _requestorInfos = [NSMutableArray array];
    return self;
}
- (instancetype)initForServicePresentationMode:(NSString *)mode withRequestorChain:(NSArray *)chain {
    if ((self = [self init])) { _presentationMode = [mode copy]; _requestorInfos = [chain mutableCopy] ?: [NSMutableArray array]; }
    return self;
}
- (instancetype)initForCarbonServicesMenuWithCopyUTIs:(NSArray *)copyUTIs pasteUTIs:(NSArray *)pasteUTIs {
    if ((self = [self init])) { _carbonCopyUTIs = [copyUTIs copy]; _carbonPasteUTIs = [pasteUTIs copy]; }
    return self;
}
- (unsigned long long)duplicateServicesMask { return _duplicateServicesMask; }
- (void)setDuplicateServicesMask:(unsigned long long)value { _duplicateServicesMask = value; }
- (BOOL)allowsAllWhitespaceText { return _flags.allowsAllWhitespaceText != 0; }
- (void)setAllowsAllWhitespaceText:(BOOL)value { _flags.allowsAllWhitespaceText = value ? 1U : 0U; }
- (BOOL)inspectsSelectionText { return _flags.inspectsSelectionText != 0; }
- (void)setInspectsSelectionText:(BOOL)value { _flags.inspectsSelectionText = value ? 1U : 0U; }
- (BOOL)requiresSelection { return _flags.requiresSelection != 0; }
- (void)setRequiresSelection:(BOOL)value { _flags.requiresSelection = value ? 1U : 0U; }
- (BOOL)qualifyEntries:(NSArray *)entries withCompletionHandler:(void (^)(BOOL))handler {
    BOOL hasQualifiedEntries = NO;
    if ([entries isKindOfClass:[NSArray class]]) {
        for (id entry in entries) {
            // Ignore malformed catalog values rather than allowing them to
            // advertise a service that cannot be represented as a menu entry.
            if (entry != nil) {
                hasQualifiedEntries = YES;
                break;
            }
        }
    }
    if (handler != nil) handler(hasQualifiedEntries);
    return hasQualifiedEntries;
}
- (id)requestorProvidingType:(id)type { (void)type; return _requestor; }
- (id)infoForRequestor:(id)requestor { (void)requestor; return nil; }
- (BOOL)_selectionExistsAndIsAllWhitespace {
    if (_stringToCheck == nil || _rangeOfStringToCheck.length == 0 ||
        _rangeOfStringToCheck.location > _stringToCheck.length ||
        _rangeOfStringToCheck.length >
            _stringToCheck.length - _rangeOfStringToCheck.location) return NO;
    NSString *selected = [_stringToCheck substringWithRange:_rangeOfStringToCheck];
    if (selected.length == 0) return NO;
    NSCharacterSet *whitespace = [NSCharacterSet whitespaceAndNewlineCharacterSet];
    for (NSUInteger i = 0; i < selected.length; i++) {
        unichar c = [selected characterAtIndex:i];
        if (![whitespace characterIsMember:c]) return NO;
    }
    return YES;
}
// TODO: Match candidate declarations against requestor send/return pasteboard
// types when the Services catalog and requestor type pipeline are available.
@end
