// SPDX-License-Identifier: MIT
#import <AppKit/NSNib.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSCoder.h>
#import <Foundation/NSKeyValueCoding.h>
#import <Foundation/NSString.h>

@implementation NSIBUserDefinedRuntimeAttributesConnector
- (NSArray *)keyPaths { return keyPaths; }
- (void)setKeyPaths:(NSArray *)value { if (keyPaths != value) keyPaths = [value copy]; }
- (NSArray *)values { return values; }
- (void)setValues:(NSArray *)value { if (values != value) values = [value copy]; }
- (id)object { return _object; }
- (void)setObject:(id)value { _object = value; }
- (void)establishConnection
{
    id target = _object;
    NSUInteger count = MIN(keyPaths.count, values.count);
    for (NSUInteger index = 0; target && index < count; index++) {
        id path = keyPaths[index];
        if ([path isKindOfClass:[NSString class]])
            [target setValue:values[index] forKeyPath:path];
    }
}
- (void)instantiateWithObjectInstantiator:(id)instantiator { (void)instantiator; [self establishConnection]; }
- (void)replaceObject:(id)object withObject:(id)replacement
{
    if (_object == object) _object = replacement;
}
- (void)encodeWithCoder:(id)coder
{
    [coder encodeObject:keyPaths forKey:@"NSKeyPaths"];
    [coder encodeObject:values forKey:@"NSValues"];
    [coder encodeObject:_object forKey:@"NSObject"];
}
- (instancetype)initWithCoder:(id)coder
{
    self = [super init];
    if (self) {
        keyPaths = [[coder decodeObjectForKey:@"NSKeyPaths"] copy];
        values = [[coder decodeObjectForKey:@"NSValues"] copy];
        _object = [coder decodeObjectForKey:@"NSObject"];
    }
    return self;
}
@end
