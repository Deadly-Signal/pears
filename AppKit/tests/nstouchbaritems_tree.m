// SPDX-License-Identifier: MIT
#import <AppKit/NSTouchBarItemTree.h>
#import <AppKit/NSTouchBarItemTreeNode.h>
#import <AppKit/NSTouchBarItemTreePosition.h>
#import <AppKit/NSTouchBarItemOverlayOptions.h>
#import <AppKit/NSTouchBarItemAttributes.h>
int main(void) {
    NSTouchBar *bar = [[NSTouchBar alloc] init];
    NSTouchBarItem *item = [[NSTouchBarItem alloc] initWithIdentifier:@"item"];
    [bar addItem:item];
    NSTouchBarItemTreeBarProviderNode *provider = [NSTouchBarItemTreeBarProviderNode nodeForTouchBar:bar];
    NSTouchBarItemTreeItemNode *leaf = [NSTouchBarItemTreeItemNode nodeForItem:item];
    provider.childNodes = @[leaf];
    NSTouchBarItemTree *tree = [[NSTouchBarItemTree alloc] initWithRootNode:provider centeredRootNode:nil];
    if (tree.leafNodes.count != 1 || [tree nodeForItem:item] != leaf) return 1;
    NSTouchBarItemTreePosition *position = [NSTouchBarItemTreePosition positionInParentNode:provider atIndex:0];
    if (position.indexInParent != 0 || position.parentNode != provider) return 2;
    NSTouchBarItemOverlayOptions *options = [NSTouchBarItemOverlayOptions overlayOptionsWithPoint:NSMakePoint(4, 5) edge:2];
    if (options.type != 1 || options.point->x != 4 || options.edge != 2) return 3;
    NSTouchBarItemAttributes *attributes = [[NSTouchBarItemAttributes alloc] init];
    attributes.frame = NSMakeRect(1, 2, 30, 10); attributes.alphaValue = 0.5;
    if (attributes.frame.size.width != 30 || attributes.alphaValue != 0.5) return 4;
    return 0;
}
