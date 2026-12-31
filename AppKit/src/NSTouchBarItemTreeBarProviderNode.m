// SPDX-License-Identifier: MIT
#import <AppKit/NSTouchBarItemTreeNode.h>
#import <AppKit/NSTouchBar.h>
@implementation NSTouchBarItemTreeBarProviderNode
+ (instancetype)nodeForTouchBar:(NSTouchBar *)bar { NSTouchBarItemTreeBarProviderNode *node = [[self alloc] init]; node->_touchBar = bar; return node; }
- (instancetype)initWithNode:(NSTouchBarItemTreeNode *)node children:(NSArray *)children {
    if ((self = [super initWithNode:node children:children])) _touchBar = [(NSTouchBarItemTreeBarProviderNode *)node touchBar];
    return self;
}
- (NSTouchBar *)touchBar { return _touchBar; }
- (NSTouchBar *)touchBarContainingChildNodes { return _touchBar; }
- (long long)touchBarLayoutDirection { return 0; }
- (NSString *)itemIdentifier { return nil; }
- (NSString *)description { return [NSString stringWithFormat:@"<%@: %@>", NSStringFromClass([self class]), _touchBar]; }
@end
