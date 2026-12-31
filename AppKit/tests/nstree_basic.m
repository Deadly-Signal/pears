// SPDX-License-Identifier: MIT
// Exercise tree navigation, parent maintenance, and controller selection.
#import <AppKit/NSTreeController.h>
#import <Foundation/NSArray.h>

int main(void)
{
    NSTreeNode *root = [NSTreeNode treeNodeWithRepresentedObject:@"root"];
    NSTreeNode *child = [NSTreeNode treeNodeWithRepresentedObject:@"child"];
    [root insertObject:child inSubNodesAtIndex:0];
    if (root.count != 1 || child.parentNode != root ||
        [root subnodeAtIndex:0] != child || child.indexPath == nil)
        return 1;
    NSTreeController *controller = [[NSTreeController alloc] init];
    [controller addObject:@"first"];
    if (controller.arrangedObjects.childNodes.count != 1 ||
        controller.selectedObjects.count != 1)
        return 2;
    [controller remove:(id)nil];
    return controller.arrangedObjects.childNodes.count == 0 ? 0 : 3;
}
