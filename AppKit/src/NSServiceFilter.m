// SPDX-License-Identifier: MIT
#import <AppKit/NSServiceFilter.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSString.h>

@implementation _NSServiceFilter
- (instancetype)init { return [super init]; }
- (unsigned long long)desiredFilterMask { return desiredFilterMask; }
- (BOOL)hasDataDetectorTypes {
    return flags.contentTypeWebURL || flags.contentTypeAnyURL || flags.contentTypeDate ||
        flags.contentTypeAddress || flags.contentTypeRadar || flags.contentTypeEmail ||
        flags.contentTypePhoneNumber || flags.contentTypeTransitInformation;
}
- (NSArray *)dataDetectorTypes {
    NSMutableArray *types = [NSMutableArray array];
    if (flags.contentTypeWebURL || flags.contentTypeAnyURL) [types addObject:@(1)];
    if (flags.contentTypeDate) [types addObject:@(2)];
    if (flags.contentTypeAddress) [types addObject:@(3)];
    if (flags.contentTypeRadar) [types addObject:@(4)];
    if (flags.contentTypeEmail) [types addObject:@(5)];
    if (flags.contentTypePhoneNumber) [types addObject:@(6)];
    if (flags.contentTypeTransitInformation) [types addObject:@(7)];
    return [types copy];
}
- (BOOL)isRequiredContext { return !flags.disqualified && (flags.sense || desiredFilterMask != 0); }
- (void)_setMenuLocations:(NSSet *)locations { menuLocations = [locations copy]; }
- (unsigned long long)serviceCategory { return desiredFilterMask; }
- (NSString *)description { return [NSString stringWithFormat:@"<_NSServiceFilter mask=%llu required=%@>", desiredFilterMask, self.isRequiredContext ? @"YES" : @"NO"]; }
- (NSString *)descriptionForTracking { return self.description; }
- (id)_descriptionInnards { return @{ @"desiredFilterMask": @(desiredFilterMask), @"wordLimit": @(wordLimit), @"characterLimit": @(characterLimit) }; }
@end
