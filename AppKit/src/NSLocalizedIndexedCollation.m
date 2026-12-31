// SPDX-License-Identifier: MIT
#import <AppKit/NSLocalizedIndexedCollation.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSString.h>
#import <Foundation/NSLocale.h>
#import <Foundation/NSMutableArray.h>
#import <objc/message.h>

@implementation _NSLocalizedIndexedCollation
+ (instancetype)currentCollation { return [[self alloc] init]; }
- (NSArray *)sectionTitles {
    static NSArray *titles;
    @synchronized ([_NSLocalizedIndexedCollation class]) {
        if (titles == nil) {
            NSMutableArray *values = [NSMutableArray arrayWithObject:@"#"];
            for (unichar c = 'A'; c <= 'Z'; c++) [values addObject:[NSString stringWithCharacters:&c length:1]];
            titles = [values copy];
        }
    }
    return titles;
}
- (long long)sectionTitleIndexForTitle:(id)title {
    if (![title isKindOfClass:[NSString class]] || [title length] == 0) return 0;
    NSString *first = [[title substringToIndex:1] uppercaseString];
    NSUInteger index = [[self sectionTitles] indexOfObject:first];
    return index == NSNotFound ? 0 : (long long)index;
}
- (long long)sectionForObject:(id)object collationStringSelector:(SEL)selector {
    if (object == nil || selector == NULL || ![object respondsToSelector:selector]) return 0;
    id value = ((id (*)(id, SEL))objc_msgSend)(object, selector);
    return [self sectionTitleIndexForTitle:value];
}
- (NSArray *)sortedArrayFromArray:(NSArray *)array collationStringSelector:(SEL)selector {
    if (array == nil) return [NSArray array];
    return [array sortedArrayUsingComparator:^NSComparisonResult(id left, id right) {
        id a = (selector != NULL && [left respondsToSelector:selector]) ? ((id (*)(id, SEL))objc_msgSend)(left, selector) : @"";
        id b = (selector != NULL && [right respondsToSelector:selector]) ? ((id (*)(id, SEL))objc_msgSend)(right, selector) : @"";
        return [[a description] compare:[b description]];
    }];
}
@end
