// SPDX-License-Identifier: MIT
#import <AppKit/NSSplitViewSplitter.h>

@implementation NSSplitViewSplitter
+ (instancetype)splitterWithIndex:(NSInteger)index parent:(id)parent
{
    return [[self alloc] initWithIndex:index parent:parent];
}
- (instancetype)initWithIndex:(NSInteger)index parent:(id)parent
{
    self = [super init];
    if (self) { _index = index; [self setAccessibilityParent:parent]; }
    return self;
}
- (NSInteger)index { return _index; }
- (NSUInteger)hash { return ((NSObject *)[self accessibilityParent]).hash ^ (NSUInteger)_index; }
- (BOOL)isEqual:(id)object
{
    return object == self || ([object isKindOfClass:[NSSplitViewSplitter class]] &&
        ((NSSplitViewSplitter *)object)->_index == _index &&
        ((NSSplitViewSplitter *)object).accessibilityParent == self.accessibilityParent);
}
@end
