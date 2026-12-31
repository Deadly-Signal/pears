// SPDX-License-Identifier: MIT
// Compatibility checks for locale sections, lookup safety and ordering.
#import <AppKit/NSLocalizedIndexedCollation.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSString.h>
#import <Foundation/NSSet.h>

@interface NLICollationFixture : NSObject
@property (nonatomic, copy) NSString *name;
- (NSString *)collationName;
@end

@implementation NLICollationFixture
- (NSString *)collationName { return _name; }
@end

int main(void)
{
    _NSLocalizedIndexedCollation *collation = [_NSLocalizedIndexedCollation currentCollation];
    NSArray *titles = [collation sectionTitles];
    if (titles.count < 2 || ![titles.lastObject isEqual:@"#"] ||
        [[NSSet setWithArray:titles] count] != titles.count)
        return 1;
    if (collation != [_NSLocalizedIndexedCollation currentCollation])
        return 2;
    long long hash = (long long)titles.count - 1;
    if ([collation sectionTitleIndexForTitle:nil] != hash ||
        [collation sectionTitleIndexForTitle:@""] != hash ||
        [collation sectionTitleIndexForTitle:@"7up"] != hash ||
        [collation sectionTitleIndexForTitle:@"!mark"] != hash)
        return 3;
    NLICollationFixture *fixture = [NLICollationFixture new];
    fixture.name = @"Éclair";
    if ([collation sectionForObject:fixture collationStringSelector:@selector(collationName)] == hash ||
        [collation sectionForObject:fixture collationStringSelector:@selector(description)] == hash ||
        [collation sectionForObject:nil collationStringSelector:@selector(collationName)] != hash)
        return 4;
    NSArray *input = @[@"zebra", @"Éclair", @"apple", @"Apple"];
    NSArray *first = [collation sortedArrayFromArray:input collationStringSelector:@selector(self)];
    NSArray *second = [collation sortedArrayFromArray:input collationStringSelector:@selector(self)];
    if (![first isEqualToArray:second] || first.count != input.count)
        return 5;
    if ([collation sortedArrayFromArray:nil collationStringSelector:NULL].count != 0)
        return 6;
    return 0;
}
