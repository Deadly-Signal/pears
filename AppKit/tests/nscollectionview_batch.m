// SPDX-License-Identifier: MIT
// Focused checks for viewport virtualization and layout invalidation.
#import <AppKit/NSCollectionView.h>
#import <Foundation/NSString.h>

@interface NSIndexPath : NSObject
+ (instancetype)indexPathWithIndexes:(const NSUInteger *)indexes
                              length:(NSUInteger)length;
- (NSUInteger)length;
- (NSUInteger)indexAtPosition:(NSUInteger)position;
@end

@interface NSClipView : NSView
@property NSRect documentVisibleRect;
@end
@interface NSView (BatchViewGeometry)
- (void)setFrameSize:(NSSize)size;
@end

@interface BatchAttributes : NSObject
@property NSRect frame;
@end
@implementation BatchAttributes
@end

@interface BatchLayout : NSObject
@property NSUInteger invalidations;
@property NSUInteger prepares;
- (id)layoutAttributesForItemAtIndexPath:(id)path;
@end
@implementation BatchLayout
- (void)invalidateLayout { ++_invalidations; }
- (void)prepareLayout { ++_prepares; }
- (id)layoutAttributesForItemAtIndexPath:(id)path
{
    NSUInteger index = [path indexAtPosition:[path length] - 1];
    BatchAttributes *attributes = [[BatchAttributes alloc] init];
    attributes.frame = NSMakeRect((double)index * 50.0, 0.0, 40.0, 20.0);
    return attributes;
}
@end

@interface BatchSource : NSObject <NSCollectionViewDataSource>
@property NSUInteger requests;
@end
@implementation BatchSource
- (NSInteger)collectionView:(id)view numberOfItemsInSection:(NSInteger)section
{ (void)view; return section == 0 ? 100 : 0; }
- (id)collectionView:(id)view itemForRepresentedObjectAtIndexPath:(id)path
{
    (void)view;
    ++_requests;
    return [NSString stringWithFormat:@"item-%lu",
        (unsigned long)[path indexAtPosition:[path length] - 1]];
}
@end

int main(void)
{
    NSCollectionView *view =
        [[NSCollectionView alloc] initWithFrame:NSMakeRect(0, 0, 100, 40)];
    NSClipView *clip = [[NSClipView alloc] initWithFrame:NSMakeRect(0, 0, 100, 40)];
    clip.documentVisibleRect = NSMakeRect(0, 0, 100, 40);
    [clip addSubview:view];
    BatchSource *source = [[BatchSource alloc] init];
    view.dataSource = source;
    BatchLayout *layout = [[BatchLayout alloc] init];
    view.collectionViewLayout = (id)layout;
    [view layout];
    if (source.requests != 2 || layout.invalidations < 1 || layout.prepares != 1)
        return 1;
    clip.documentVisibleRect = NSMakeRect(500, 0, 100, 40);
    [view layout];
    if (source.requests != 4 || layout.prepares != 1)
        return 2;
    [view setFrameSize:NSMakeSize(120, 40)];
    [view layout];
    if (layout.prepares != 2)
        return 3;
    return 0;
}
