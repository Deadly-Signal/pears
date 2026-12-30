// SPDX-License-Identifier: MIT
#import <AppKit/NSBrowserCell.h>

int main(void)
{
    NSBrowserCell *cell = [[NSBrowserCell alloc] initTextCell:@"Folder"];
    if (cell == nil || cell.isLeaf || cell.isLoaded) return 1;

    cell.leaf = YES;
    cell.loaded = YES;
    if (!cell.isLeaf || !cell.isLoaded) return 2;

    [cell setLoaded:NO];
    cell.leaf = NO;
    if (cell.isLeaf || cell.isLoaded) return 3;

    [cell setImage:nil];
    cell.alternateImage = nil;
    if (cell.image != nil || cell.alternateImage != nil) return 4;
    return 0;
}
