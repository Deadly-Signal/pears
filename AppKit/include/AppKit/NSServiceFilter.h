// SPDX-License-Identifier: MIT
#import <Foundation/NSObject.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSSet.h>
@class _NSServiceEntry;
@interface _NSServiceFilter : NSObject {
@private
    unsigned long long desiredFilterMask;
    unsigned int wordLimit;
    unsigned int characterLimit;
    _NSServiceEntry *entry;
    id bundleIdentifier;
    id textScript;
    id textLanguage;
    NSArray *linkSchemes;
    NSArray *nonstandardContentTypes;
    NSSet *menuLocations;
    struct { unsigned int contentTypeWebURL:1; unsigned int contentTypeAnyURL:1; unsigned int contentTypeDate:1; unsigned int contentTypeAddress:1; unsigned int contentTypeFilePath:1; unsigned int contentTypeRadar:1; unsigned int contentTypeEmail:1; unsigned int contentTypePhoneNumber:1; unsigned int contentTypeTransitInformation:1; unsigned int requiresCJKInputSource:1; unsigned int requiresAnyCharacterBeHalfWidth:1; unsigned int requiresAnyCharacterBeFullWidth:1; unsigned int requiresNonIdentityTraditionalToSimpleConversion:1; unsigned int requiresNonIdentitySimpleToTraditionalConversion:1; unsigned int disqualified:1; unsigned int sense:1; unsigned int reserved:16; } flags;
}
- (unsigned long long)desiredFilterMask;
- (BOOL)hasDataDetectorTypes;
- (BOOL)isRequiredContext;
- (NSArray *)dataDetectorTypes;
- (void)_setMenuLocations:(NSSet *)locations;
@end
