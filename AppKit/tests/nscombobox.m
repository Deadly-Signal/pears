// SPDX-License-Identifier: MIT
// Fixture covers in-memory items, data-source forwarding, and completion.
#import <AppKit/NSComboBox.h>
#import <Foundation/NSArray.h>

@interface ComboBoxFixtureSource : NSObject <NSComboBoxDataSource, NSComboBoxDelegate,
    NSTextFieldDelegate>
@end
@implementation ComboBoxFixtureSource
- (NSInteger)numberOfItemsInComboBox:(id)comboBox { (void)comboBox; return 2; }
- (id)comboBox:(id)comboBox objectValueForItemAtIndex:(NSInteger)index
{
    (void)comboBox;
    return index == 0 ? @"Alpha" : index == 1 ? @"Beta" : nil;
}
- (NSString *)comboBox:(id)comboBox completedString:(NSString *)string
{
    (void)comboBox;
    return [string isEqualToString:@"Al"] ? @"Alpha" : string;
}
@end

int main(void)
{
    NSComboBox *box = [[NSComboBox alloc] initWithFrame:NSZeroRect];
    [box addItemsWithObjectValues:@[@"One", @"Two"]];
    if (box.numberOfItems != 2 ||
        ![[box itemObjectValueAtIndex:1] isEqual:@"Two"])
        return 1;
    [box selectItemAtIndex:1];
    if (box.indexOfSelectedItem != 1 ||
        ![box.objectValueOfSelectedItem isEqual:@"Two"])
        return 2;
    [box removeItemAtIndex:1];
    if (box.numberOfItems != 1 || box.indexOfSelectedItem != -1)
        return 3;

    ComboBoxFixtureSource *source = [ComboBoxFixtureSource new];
    box.dataSource = source;
    box.delegate = source;
    box.usesDataSource = 1;
    box.completes = 1;
    if (box.numberOfItems != 2 ||
        ![[box itemObjectValueAtIndex:0] isEqual:@"Alpha"] ||
        ![[box comboBox:nil completedString:@"Al"] isEqual:@"Alpha"])
        return 4;
    box.usesDataSource = 0;
    [box removeAllItems];
    [box addItemsWithObjectValues:@[@"Alpine", @"Beta"]];
    if (![[box comboBox:nil completedString:@"al"] isEqual:@"Alpine"])
        return 5;
    [box addItemWithObjectValue:@"Albatross"];
    if (![[box comboBox:nil completedString:@"Al"] isEqual:@"Al"])
        return 6;
    [box removeAllItems];
    [box addItemsWithObjectValues:@[@"Alpine", @"ALPINE"]];
    if (![[box comboBox:nil completedString:@"al"] isEqual:@"Alpine"])
        return 7;
    [box addItemWithObjectValue:@"Albatross"];
    if (![[box comboBox:nil completedString:@"al"] isEqual:@"al"])
        return 8;
    box.completes = 0;
    if (![[box comboBox:nil completedString:@"Al"] isEqual:@"Al"])
        return 9;
    [box removeAllItems];
    return box.numberOfItems == 0 && box.indexOfSelectedItem == -1 ? 0 : 10;
}
