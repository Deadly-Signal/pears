// SPDX-License-Identifier: MIT
#import <AppKit/NSTouchBarItemTreePosition.h>
#import <Foundation/NSString.h>
@implementation NSTouchBarItemTreePosition
+ (instancetype)positionInParentNode:(NSTouchBarItemTreeNode<NSTouchBarItemTreeParentNode> *)node atIndex:(long long)index {
    NSTouchBarItemTreePosition *position = [[self alloc] init]; position->_parentNode = node; position->_indexInParent = index; return position;
}
- (NSTouchBarItemTreeNode *)parentNode { return _parentNode; }
- (long long)indexInParent { return _indexInParent; }
- (id)copyWithZone:(NSZone *)zone { (void)zone; return self; }
- (BOOL)isEqual:(id)object { return object == self || ([object isKindOfClass:[NSTouchBarItemTreePosition class]] && [(NSTouchBarItemTreePosition *)object parentNode] == _parentNode && [(NSTouchBarItemTreePosition *)object indexInParent] == _indexInParent); }
- (NSString *)description { return [NSString stringWithFormat:@"<%@: parent=%@ index=%lld>", NSStringFromClass([self class]), _parentNode, _indexInParent]; }
@end
