// SPDX-License-Identifier: MIT
#import <AppKit/NSFontCollection.h>
#import <AppKit/NSMutableFontCollection.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <assert.h>

int main(void)
{
    NSDictionary *first = @{ @"family": @"Example" };
    NSDictionary *second = @{ @"family": @"Another" };
    NSMutableFontCollection *collection =
        [NSMutableFontCollection fontCollectionWithDescriptors:@[first]];
    assert(collection.queryDescriptors.count == 1);
    [collection addQueryForDescriptors:@[second, first]];
    assert(collection.queryDescriptors.count == 2);
    [collection removeQueryForDescriptors:@[first]];
    assert(collection.queryDescriptors.count == 1);
    [collection setExclusionDescriptors:@[first]];
    assert(collection.exclusionDescriptors.count == 1);
    assert([collection matchingDescriptorsForFamily:@"Another"].count == 1);
    NSFontCollection *copy = [collection copy];
    assert(copy.queryDescriptors.count == 1);
    assert([NSFontCollection fontCollectionWithName:@"missing"] != nil);
    assert([NSFontCollection allFontCollectionNames].count >= 4);
    assert([NSFontCollection renameFontCollectionWithName:@"missing"
        visibility:NSFontCollectionVisibilityUser toName:@"renamed" error:NULL]);
    assert([NSFontCollection fontCollectionWithName:@"renamed"] != nil);
    assert([NSFontCollection hideFontCollectionWithName:@"renamed"
        visibility:NSFontCollectionVisibilityUser error:NULL]);
    return 0;
}
