// SPDX-License-Identifier: MIT
#import <AppKit/NSBrowserCell.h>
#import <AppKit/NSImage.h>
#import <Foundation/NSGeometry.h>

static NSImage *PearsTestBranchImage;
static NSImage *PearsTestHighlightedBranchImage;

@interface PearsTestBrowserCell : NSBrowserCell
@end

@implementation PearsTestBrowserCell
+ (NSImage *)branchImage { return PearsTestBranchImage; }
+ (NSImage *)highlightedBranchImage { return PearsTestHighlightedBranchImage; }
@end

@interface NSBrowserCell (PearsBrowserCellTestSurface)
- (struct CGSize)_branchImageReservedSize;
- (struct CGRect)_branchImageReservedRectForBounds:(struct CGRect)bounds
                                            inView:(id)view;
- (struct CGRect)_branchImageRectForBounds:(struct CGRect)bounds inView:(id)view;
- (struct CGRect)_titleReservedRectForBounds:(struct CGRect)bounds;
- (struct CGRect)_imageReservedRectForBounds:(struct CGRect)bounds;
- (NSImage *)_currentImageWithView:(id)view;
- (NSImage *)_currentBranchImageWithView:(id)view;
- (signed char)_branchImageEnabled;
- (void)_setBranchImageEnabled:(signed char)enabled;
- (NSUInteger)hitTestForEvent:(NSEvent *)event
                       inRect:(struct CGRect)rect
                       ofView:(id)view;
@end

int main(void)
{
    PearsTestBranchImage = [[NSImage alloc] init];
    PearsTestHighlightedBranchImage = [[NSImage alloc] init];
    PearsTestBranchImage.size = (NSSize){ 8.0, 6.0 };
    PearsTestHighlightedBranchImage.size = (NSSize){ 10.0, 6.0 };

    NSBrowserCell *cell = [[PearsTestBrowserCell alloc] initTextCell:@"Folder"];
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
    normalImage.size = (NSSize){ 20.0, 10.0 };
    alternateImage.size = (NSSize){ 40.0, 20.0 };
    cell.image = normalImage;
    cell.alternateImage = alternateImage;
    [cell setState:0];
    if ([cell _currentImageWithView:nil] != normalImage) return 7;
    struct CGRect imageRect = [cell imageRectForBounds:(struct CGRect){ { 5.0, 7.0 }, { 50.0, 30.0 } }];
    if (imageRect.origin.x != 15.0 || imageRect.origin.y != 17.0 ||
        imageRect.size.width != 20.0 || imageRect.size.height != 10.0) return 14;
    [cell setState:1];
    if ([cell _currentImageWithView:nil] != alternateImage) return 8;
    imageRect = [cell imageRectForBounds:(struct CGRect){ { 5.0, 7.0 }, { 50.0, 30.0 } }];
    if (imageRect.origin.x != 5.0 || imageRect.origin.y != 12.0 ||
        imageRect.size.width != 40.0 || imageRect.size.height != 20.0) return 15;
    imageRect = [cell imageRectForBounds:(struct CGRect){ { 5.0, 7.0 }, { 10.0, 10.0 } }];
    if (imageRect.origin.x != 5.0 || imageRect.origin.y != 9.5 ||
        imageRect.size.width != 10.0 || imageRect.size.height != 5.0) return 16;
    cell.alternateImage = nil;
    if ([cell _currentImageWithView:nil] != normalImage) return 9;
    cell.image = nil;
    imageRect = [cell imageRectForBounds:(struct CGRect){ { 5.0, 7.0 }, { 50.0, 30.0 } }];
    if (imageRect.size.width != 0.0 || imageRect.size.height != 0.0) return 17;
    cell.image = normalImage;

    struct CGRect rowBounds = { { 5.0, 7.0 }, { 50.0, 16.0 } };
    struct CGRect branchRect = [cell _branchImageReservedRectForBounds:rowBounds
                                                                 inView:nil];
    if (branchRect.origin.x != 47.0 || branchRect.origin.y != 7.0 ||
        branchRect.size.width != 8.0 || branchRect.size.height != 16.0) return 10;
    struct CGSize branchSize = [cell _branchImageReservedSize];
    if (branchSize.width != 8.0 || branchSize.height != 6.0) return 18;
    struct CGRect branchImageRect = [cell _branchImageRectForBounds:rowBounds
                                                             inView:nil];
    if (branchImageRect.origin.x != 47.0 || branchImageRect.origin.y != 12.0 ||
        branchImageRect.size.width != 8.0 || branchImageRect.size.height != 6.0) return 19;

    struct CGRect imageReserved = [cell _imageReservedRectForBounds:rowBounds];
    if (imageReserved.origin.x != 5.0 || imageReserved.size.width != 40.0 ||
        imageReserved.size.height != 16.0) return 20;
    struct CGRect titleReserved = [cell _titleReservedRectForBounds:rowBounds];
    if (titleReserved.origin.x != 45.0 || titleReserved.size.width != 2.0 ||
        titleReserved.size.height != 16.0) return 21;
    [cell setHighlighted:YES];
    if ([cell _currentBranchImageWithView:nil] != PearsTestHighlightedBranchImage) return 22;
    branchRect = [cell _branchImageReservedRectForBounds:rowBounds inView:nil];
    if (branchRect.origin.x != 45.0 || branchRect.size.width != 10.0) return 23;
    cell.leaf = YES;
    branchRect = [cell _branchImageReservedRectForBounds:rowBounds inView:nil];
    if (branchRect.size.width != 0.0 || [cell _branchImageReservedSize].width != 0.0) return 24;
    cell.leaf = NO;

    [cell _setBranchImageEnabled:NO];
    if ([cell _branchImageEnabled] || [cell _currentBranchImageWithView:nil] != nil) return 11;
    [cell _setBranchImageEnabled:YES];
    if (![cell _branchImageEnabled] || [cell _currentBranchImageWithView:nil] == nil) return 12;
    [cell setEnabled:NO];
    if ([cell _currentBranchImageWithView:nil] != nil) return 13;
    return 0;
}
