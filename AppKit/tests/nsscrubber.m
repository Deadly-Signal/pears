// SPDX-License-Identifier: MIT
// Host fixture for scrubber data, selection, layout, and reusable item state.
#import <AppKit/NSScrubber.h>
#import <Foundation/NSString.h>

@interface NSScrubberFixtureDataSource : NSObject <NSScrubberDataSource>
@end

@implementation NSScrubberFixtureDataSource
- (NSInteger)numberOfItemsForScrubber:(NSScrubber *)scrubber
{
    (void)scrubber;
    return 4;
}
- (NSScrubberItemView *)scrubber:(NSScrubber *)scrubber viewForItemAtIndex:(NSInteger)index
{
    (void)scrubber;
    NSScrubberTextItemView *view =
        [[NSScrubberTextItemView alloc] initWithFrame:NSZeroRect];
    view.title = [NSString stringWithFormat:@"Item %ld", (long)index];
    return view;
}
@end

int main(void)
{
    NSScrubberFlowLayout *layout = [[NSScrubberFlowLayout alloc] init];
    layout.itemSize = NSMakeSize(32.0, 20.0);
    layout.itemSpacing = 4.0;
    NSScrubber *scrubber = [[NSScrubber alloc]
        initWithFrame:NSMakeRect(0.0, 0.0, 100.0, 20.0) scrubberLayout:layout];
    NSScrubberFixtureDataSource *source = [[NSScrubberFixtureDataSource alloc] init];
    scrubber.dataSource = source;
    [scrubber reloadData];
    if (scrubber.numberOfItems != 4 || [scrubber itemViewForItemAtIndex:4] != nil)
        return 1;
    scrubber.selectedIndex = 2;
    if (scrubber.selectedIndex != 2 || scrubber.selectionIndex != 2)
        return 2;
    NSScrubberLayoutAttributes *attributes = [layout layoutAttributesForItemAtIndex:3];
    if (attributes == nil || attributes.frame.origin.x != 108.0 ||
        attributes.frame.size.width != 32.0)
        return 3;
    NSScrubberLayoutAttributes *copy = [attributes copy];
    if (![copy isEqual:attributes])
        return 4;
    NSScrubberTextItemView *item = (NSScrubberTextItemView *)
        [scrubber itemViewForItemAtIndex:0];
    if (![item.title isEqualToString:@"Item 0"])
        return 5;
    [item prepareForReuse];
    if (item.isSelected || item.isHighlighted)
        return 6;
    return 0;
}
