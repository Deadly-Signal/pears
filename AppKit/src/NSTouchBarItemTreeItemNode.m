// SPDX-License-Identifier: MIT
#import <AppKit/NSTouchBarItemTreeNode.h>
#import <AppKit/NSTouchBarItem.h>
@implementation NSTouchBarItemTreeItemNode
+ (instancetype)nodeForItem:(NSTouchBarItem *)item { return [[self alloc] initWithItem:item]; }
- (instancetype)initWithItem:(NSTouchBarItem *)item { if ((self = [super init])) _item = item; return self; }
- (instancetype)initWithNode:(NSTouchBarItemTreeNode *)node children:(NSArray *)children {
    if ((self = [super initWithNode:node children:children])) _item = [(NSTouchBarItemTreeItemNode *)node item];
    return self;
}
- (NSTouchBarItem *)item { return _item; }
- (NSString *)itemIdentifier { return _item.identifier; }
- (NSString *)description { return [NSString stringWithFormat:@"<%@: %@>", NSStringFromClass([self class]), self.itemIdentifier ?: @"(no identifier)"]; }
@end
