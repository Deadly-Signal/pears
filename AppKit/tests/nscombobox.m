// SPDX-License-Identifier: MIT
// Fixture covers in-memory items, data-source forwarding, and completion.
#import <AppKit/NSComboBox.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSNotification.h>

@interface ComboBoxFixtureSource : NSObject <NSComboBoxDataSource, NSComboBoxDelegate,
    NSTextFieldDelegate>
@property (nonatomic) NSInteger didChangeCount;
@property (nonatomic) NSInteger isChangingCount;
@property (nonatomic) NSUInteger stringValueIndex;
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
- (NSUInteger)comboBox:(id)comboBox indexOfItemWithStringValue:(NSString *)value
{
    (void)comboBox;
    (void)value;
    return self.stringValueIndex;
}
- (void)comboBoxSelectionDidChange:(id)notification
{
    (void)notification;
    self.didChangeCount++;
}
- (void)comboBoxSelectionIsChanging:(id)notification
{
    (void)notification;
    self.isChangingCount++;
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
    source.stringValueIndex = 1;
    if ([box comboBoxCell:nil indexOfItemWithStringValue:@"Beta"] != 1 ||
        [box comboBoxCell:nil indexOfItemWithStringValue:nil] != NSNotFound)
        return 12;
    source.stringValueIndex = NSNotFound;
    if ([box comboBoxCell:nil indexOfItemWithStringValue:@"Beta"] != NSNotFound)
        return 13;
    __block NSInteger didChangeNotifications = 0;
    __block NSInteger changingNotifications = 0;
    id didChangeObserver = [[NSNotificationCenter defaultCenter]
        addObserverForName:NSComboBoxSelectionDidChangeNotification object:box
        queue:nil usingBlock:^(NSNotification *notification) {
            (void)notification;
            didChangeNotifications++;
        }];
    id changingObserver = [[NSNotificationCenter defaultCenter]
        addObserverForName:NSComboBoxSelectionIsChangingNotification object:box
        queue:nil usingBlock:^(NSNotification *notification) {
            (void)notification;
            changingNotifications++;
        }];
    [box comboBoxCellSelectionIsChanging:nil];
    [box selectItemAtIndex:0];
    [[NSNotificationCenter defaultCenter] removeObserver:didChangeObserver];
    [[NSNotificationCenter defaultCenter] removeObserver:changingObserver];
    if (box.numberOfItems != 2 ||
        ![[box itemObjectValueAtIndex:0] isEqual:@"Alpha"] ||
        ![[box comboBox:nil completedString:@"Al"] isEqual:@"Alpha"] ||
        source.didChangeCount != 1 || source.isChangingCount != 1 ||
        didChangeNotifications != 1 || changingNotifications != 1)
        return 4;
    box.usesDataSource = 0;
    [box removeAllItems];
    [box addItemsWithObjectValues:@[@"Alpine", @"Beta"]];
    if ([box comboBoxCell:nil indexOfItemWithStringValue:@"Beta"] != 1 ||
        [box comboBoxCell:nil indexOfItemWithStringValue:@"beta"] != NSNotFound ||
        [box comboBoxCell:nil indexOfItemWithStringValue:nil] != NSNotFound)
        return 14;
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
    box.completes = 1;
    if (![[box comboBox:nil completedString:@""] isEqual:@""])
        return 10;
    [box removeAllItems];
    return box.numberOfItems == 0 && box.indexOfSelectedItem == -1 ? 0 : 11;
}
