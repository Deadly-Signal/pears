// SPDX-License-Identifier: MIT
// Focused selection, data source, and popup configuration regression coverage.
#import <AppKit/NSComboBox.h>
#import <AppKit/NSEvent.h>
#import <Foundation/NSArray.h>

@interface ComboPopupKeyEvent : NSObject
@property (nonatomic) unsigned short keyCode;
@end
@implementation ComboPopupKeyEvent
@end

@interface ComboSelectionSource : NSObject <NSComboBoxDataSource>
@property (nonatomic, copy) NSArray *values;
@end
@implementation ComboSelectionSource
- (NSInteger)numberOfItemsInComboBox:(id)comboBox
{
    (void)comboBox;
    return (NSInteger)self.values.count;
}
- (id)comboBox:(id)comboBox objectValueForItemAtIndex:(NSInteger)index
{
    (void)comboBox;
    return index >= 0 && index < (NSInteger)self.values.count ?
        self.values[(NSUInteger)index] : nil;
}
@end

int main(void)
{
    NSComboBox *box = [[NSComboBox alloc] initWithFrame:NSZeroRect];
    box.numberOfVisibleItems = 8;
    if (box.numberOfVisibleItems != 8)
        return 1;

    [box addItemsWithObjectValues:@[@"first", @"second", @"third"]];
    [box selectItemAtIndex:1];
    [box insertItemWithObjectValue:@"zero" atIndex:0];
    if (box.indexOfSelectedItem != 2 ||
        ![box.objectValueOfSelectedItem isEqual:@"second"])
        return 2;
    [box removeItemAtIndex:0];
    if (box.indexOfSelectedItem != 1)
        return 3;
    [box removeItemAtIndex:1];
    if (box.indexOfSelectedItem != -1)
        return 4;

    ComboSelectionSource *source = [ComboSelectionSource new];
    source.values = @[@"external-a", @"external-b"];
    box.dataSource = source;
    box.usesDataSource = 1;
    [box reloadData];
    [box selectItemAtIndex:1];
    if (box.numberOfItems != 2 ||
        ![box.objectValueOfSelectedItem isEqual:@"external-b"])
        return 5;
    source.values = @[@"replacement"];
    [box reloadData];
    if (box.indexOfSelectedItem != -1 ||
        ![[box itemObjectValueAtIndex:0] isEqual:@"replacement"])
        return 6;
    box.numberOfVisibleItems = -3;
    if (box.numberOfVisibleItems != 0)
        return 7;

    box.usesDataSource = 0;
    [box addItemsWithObjectValues:@[@"popup-a", @"popup-b"]];
    [box mouseDown:nil];
    ComboPopupKeyEvent *escape = [ComboPopupKeyEvent new];
    escape.keyCode = 53;
    [box keyDown:(NSEvent *)escape];
    return box.indexOfSelectedItem == -1 ? 0 : 8;
}
