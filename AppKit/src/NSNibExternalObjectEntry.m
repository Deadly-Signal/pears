// SPDX-License-Identifier: MIT
#import <AppKit/NSNib.h>
#import <Foundation/NSString.h>

@implementation NSNibExternalObjectEntry
+ (id)entryWithKey:(id)key forObject:(id)object { return [[self alloc] initWithKey:key object:object]; }
- (id)initWithKey:(id)key object:(id)object
{
    self = [super init];
    if (self) { _key = [key copy]; _object = object; _objectDescription = [[object description] copy]; }
    return self;
}
- (NSString *)key { return _key; }
- (NSString *)objectDescription { return _objectDescription; }
- (id)object { return _object; }
@end
