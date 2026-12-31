// SPDX-License-Identifier: MIT
#import <AppKit/NSNib.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSCoder.h>
#import <Foundation/NSString.h>
#import <objc/message.h>

@implementation NSNibOutletCollectionConnector
- (NSString *)runtimeCollectionClassName { return _runtimeCollectionClassName; }
- (void)setRuntimeCollectionClassName:(NSString *)name
{ if (_runtimeCollectionClassName != name) _runtimeCollectionClassName = [name copy]; }
- (signed char)addsContentToExistingCollection { return _addsContentToExistingCollection; }
- (void)setAddsContentToExistingCollection:(signed char)value { _addsContentToExistingCollection = value; }
- (void)establishConnection
{
    id source = self.source, child = self.destination;
    NSString *label = self.label;
    if (!source || !child || label.length == 0) return;
    SEL getter = NSSelectorFromString(label);
    id collection = [source respondsToSelector:getter] ?
        ((id (*)(id, SEL))objc_msgSend)(source, getter) : nil;
    if (![collection isKindOfClass:[NSArray class]]) collection = nil;
    NSMutableArray *items = collection ? [collection mutableCopy] : [NSMutableArray array];
    if (collection != nil && !_addsContentToExistingCollection) items = [NSMutableArray array];
    [items addObject:child];
    // TODO: Support non-array collection classes after Tahoe's expected mutability
    // and insertion contract is measured; arbitrary archived classes are not loaded.
    SEL setter = NSSelectorFromString([NSString stringWithFormat:@"set%@%@:",
        [[label substringToIndex:1] uppercaseString], [label substringFromIndex:1]]);
    if ([source respondsToSelector:setter])
        ((void (*)(id, SEL, id))objc_msgSend)(source, setter, items);
}
- (void)instantiateWithObjectInstantiator:(id)instantiator
{ (void)instantiator; [self establishConnection]; }
- (void)encodeWithCoder:(id)coder
{
    [super encodeWithCoder:coder];
    [coder encodeObject:_runtimeCollectionClassName forKey:@"NSRuntimeCollectionClassName"];
    [coder encodeBool:_addsContentToExistingCollection forKey:@"NSAddsContentToExistingCollection"];
}
- (instancetype)initWithCoder:(id)coder
{
    self = [super initWithCoder:coder];
    if (self) {
        _runtimeCollectionClassName = [[coder decodeObjectForKey:@"NSRuntimeCollectionClassName"] copy];
        _addsContentToExistingCollection = [coder decodeBoolForKey:@"NSAddsContentToExistingCollection"];
    }
    return self;
}
@end
