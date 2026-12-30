// SPDX-License-Identifier: MIT
#import <AppKit/NSCell.h>
#import <AppKit/NSControl.h>
#import <AppKit/NSImage.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSAttributedString.h>

int main(void)
{
    NSCell *cell = [[NSCell alloc] initTextCell:@"Value"];
    NSControl *control = [[NSControl alloc] initWithFrame:NSZeroRect];
    NSAttributedString *rich = [[NSAttributedString alloc] initWithString:@"Rich"];
    if (!cell.hasValidObjectValue) return 1;
    cell.attributedStringValue = rich;
    if (![cell.attributedStringValue.string isEqualToString:@"Rich"] ||
        ![cell.stringValue isEqualToString:@"Rich"]) {
        return 1;
    }

    if (![cell.stringValue isEqualToString:@"Value"] ||
        ![cell.title isEqualToString:@"Value"] ||
        ![cell.objectValue isEqual:@"Value"]) {
        return 1;
    }

    cell.objectValue = @42;
    if (!cell.hasValidObjectValue) return 1;
    if (cell.objectValue != nil && ![cell.stringValue isEqualToString:@"42"]) {
        return 1;
    }
    if (![cell.attributedStringValue.string isEqualToString:@"42"]) return 1;
    NSMutableString *mutableValue = [NSMutableString stringWithString:@"before"];
    cell.objectValue = mutableValue;
    (void)cell.attributedStringValue;
    [mutableValue setString:@"after"];
    cell.objectValue = mutableValue;
    if (![cell.stringValue isEqualToString:@"after"] ||
        ![cell.attributedStringValue.string isEqualToString:@"after"]) {
        return 1;
    }
    cell.title = @"Updated";
    if (![cell.objectValue isEqual:@"Updated"] ||
        ![cell.stringValue isEqualToString:@"Updated"]) {
        return 1;
    }
    cell.attributedStringValue = nil;
    if (![cell.attributedStringValue.string isEqualToString:@"Updated"]) {
        return 1;
    }
    cell.objectValue = @42;
    if (cell.intValue != 42 || cell.integerValue != 42 ||
        cell.floatValue != 42.0f || cell.doubleValue != 42.0) {
        return 1;
    }
    [cell setIntegerValue:123];
    if (![cell.stringValue isEqualToString:@"123"] ||
        cell.integerValue != 123) {
        return 1;
    }
    [cell setDoubleValue:2.5];
    if (cell.doubleValue != 2.5 || cell.floatValue != 2.5f) return 1;
    [cell setIntValue:-7];
    if (cell.intValue != -7 || ![cell.stringValue isEqualToString:@"-7"]) {
        return 1;
    }

    if (cell.state != 0 || cell.isHighlighted || cell.controlView != nil) {
        return 1;
    }

    cell.state = 1;
    cell.highlighted = YES;
    cell.controlView = control;
    if (cell.state != 1 || !cell.isHighlighted || cell.controlView != control) {
        return 1;
    }

    cell.state = -1;
    if (cell.state != -1) return 1;
    cell.state = -9;
    if (cell.state != -1) return 1;
    cell.state = 9;
    if (cell.state != 1) return 1;

    id represented = @17;
    cell.representedObject = represented;
    if (cell.representedObject != represented) return 1;
    NSImage *image = [[NSImage alloc] init];
    cell.image = image;
    if (cell.image != image) return 1;
    cell.image = nil;
    cell.representedObject = nil;
    if (cell.image != nil || cell.representedObject != nil) return 1;

    cell.state = 0;
    cell.highlighted = NO;
    cell.controlView = nil;
    if (cell.state != 0 || cell.isHighlighted || cell.controlView != nil)
        return 1;

    return 0;
}
