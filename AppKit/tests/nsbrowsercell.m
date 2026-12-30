// SPDX-License-Identifier: MIT
#import <AppKit/NSBrowserCell.h>
#import <AppKit/NSImage.h>

@interface NSBrowserCell (PearsBrowserCellTestSurface)
- (NSImage *)_currentImageWithView:(id)view;
@end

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

    NSImage *normalImage = [[NSImage alloc] init];
    NSImage *alternateImage = [[NSImage alloc] init];
    cell.image = normalImage;
    cell.alternateImage = alternateImage;
    [cell setState:0];
    if ([cell _currentImageWithView:nil] != normalImage) return 7;
    [cell setState:1];
    if ([cell _currentImageWithView:nil] != alternateImage) return 8;
    cell.alternateImage = nil;
    if ([cell _currentImageWithView:nil] != normalImage) return 9;
    return 0;
}
