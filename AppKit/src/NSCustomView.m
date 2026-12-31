// SPDX-License-Identifier: MIT
#import <AppKit/NSCustomView.h>
#import <Foundation/NSString.h>

@implementation NSCustomView
- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    return self;
}
- (NSString *)className { return className; }
- (void)setClassName:(NSString *)name
{
    if (className != name) className = [name copy];
}
- (id)nibInstantiateWithObjectInstantiator:(id)instantiator
{
    (void)instantiator;
    if (view) return view;
    Class cls = className ? NSClassFromString(className) : Nil;
    if (!cls || ![cls isSubclassOfClass:[NSView class]]) return self;
    view = [[cls alloc] initWithFrame:[self frame]];
    if (view) [view setAutoresizingMask:[self autoresizingMask]];
    return view ?: self;
}
- (void)encodeWithCoder:(NSCoder *)coder
{
    [coder encodeObject:className forKey:@"NSClassName"];
    [coder encodeObject:view forKey:@"NSView"];
}
- (instancetype)initWithCoder:(NSCoder *)coder
{
    self = [self initWithFrame:NSZeroRect];
    if (self) {
        className = [[coder decodeObjectForKey:@"NSClassName"] copy];
        view = [coder decodeObjectForKey:@"NSView"];
    }
    return self;
}
@end
