// SPDX-License-Identifier: MIT
#import <AppKit/NSBrowserCell.h>

int main(void)
{
    NSBrowserCell *cell = [[NSBrowserCell alloc] initTextCell:@"Folder"];
    if (cell == nil || cell.isLeaf || cell.isLoaded) return 1;
    if (cell.state != 0 || cell.isHighlighted) return 2;

    cell.leaf = YES;
    cell.loaded = YES;
    if (!cell.isLeaf || !cell.isLoaded) return 3;

    [cell set];
    if (cell.state != 1 || !cell.isHighlighted) return 4;

    [cell setLoaded:NO];
    cell.leaf = NO;
    if (cell.isLeaf || cell.isLoaded) return 5;

    [cell setImage:nil];
    cell.alternateImage = nil;
    if (cell.image != nil || cell.alternateImage != nil) return 6;
    return 0;
}
