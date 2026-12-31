// SPDX-License-Identifier: MIT
#import <AppKit/NSCell.h>
#import <AppKit/NSControl.h>
#import <AppKit/NSImage.h>
#import <AppKit/NSEvent.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSAttributedString.h>

@interface NSCellTestCoder : NSCoder {
    id _contents;
    BOOL _disabled;
    BOOL _editable;
    BOOL _selectable;
    BOOL _state;
    BOOL _mixed;
    BOOL _highlighted;
    BOOL _bezeled;
    BOOL _bordered;
    NSInteger _alignment;
}
- (void)encodeObject:(id)object forKey:(NSString *)key;
- (id)decodeObjectForKey:(NSString *)key;
- (void)encodeBool:(BOOL)value forKey:(NSString *)key;
- (BOOL)decodeBoolForKey:(NSString *)key;
- (void)encodeInteger:(NSInteger)value forKey:(NSString *)key;
- (NSInteger)decodeIntegerForKey:(NSString *)key;
@end

@implementation NSCellTestCoder
- (void)encodeObject:(id)object forKey:(NSString *)key
{
    if ([key isEqualToString:@"NSContents"]) _contents = object;
}
- (id)decodeObjectForKey:(NSString *)key
{
    return [key isEqualToString:@"NSContents"] ? _contents : nil;
}
- (void)encodeBool:(BOOL)value forKey:(NSString *)key
{
    if ([key isEqualToString:@"NSDisabled"]) _disabled = value;
    else if ([key isEqualToString:@"NSEditable"]) _editable = value;
    else if ([key isEqualToString:@"NSSelectable"]) _selectable = value;
    else if ([key isEqualToString:@"NSState"]) _state = value;
    else if ([key isEqualToString:@"NSMixedState"]) _mixed = value;
    else if ([key isEqualToString:@"NSHighlighted"]) _highlighted = value;
    else if ([key isEqualToString:@"NSBezeled"]) _bezeled = value;
    else if ([key isEqualToString:@"NSBordered"]) _bordered = value;
}
- (BOOL)decodeBoolForKey:(NSString *)key
{
    if ([key isEqualToString:@"NSDisabled"]) return _disabled;
    if ([key isEqualToString:@"NSEditable"]) return _editable;
    if ([key isEqualToString:@"NSSelectable"]) return _selectable;
    if ([key isEqualToString:@"NSState"]) return _state;
    if ([key isEqualToString:@"NSMixedState"]) return _mixed;
    if ([key isEqualToString:@"NSHighlighted"]) return _highlighted;
    if ([key isEqualToString:@"NSBezeled"]) return _bezeled;
    if ([key isEqualToString:@"NSBordered"]) return _bordered;
    return NO;
}
- (void)encodeInteger:(NSInteger)value forKey:(NSString *)key
{
    if ([key isEqualToString:@"NSAlignment"]) _alignment = value;
}
- (NSInteger)decodeIntegerForKey:(NSString *)key
{
    return [key isEqualToString:@"NSAlignment"] ? _alignment : 0;
}
@end

int main(void)
{
    NSCell *cell = [[NSCell alloc] initTextCell:@"Value"];
    NSControl *control = [[NSControl alloc] initWithFrame:NSZeroRect];
    NSEvent *hitEvent = [NSEvent enterExitEventWithType:NSEventTypeMouseEntered
                                                location:NSMakePoint(10.0, 10.0)
                                           modifierFlags:0 timestamp:0.0
                                            windowNumber:0 context:nil
                                             eventNumber:0 trackingNumber:0
                                                  userData:NULL];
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
    cell.editable = YES;
    cell.selectable = NO;
    cell.continuous = YES;
    if (!cell.isEditable || cell.isSelectable || !cell.isContinuous)
        return 1;
    cell.continuous = NO;
    if (cell.isContinuous)
        return 1;
    if (hitEvent == nil) return 1;
    NSRect hitRect = { { 0.0, 0.0 }, { 20.0, 20.0 } };
    cell.cellType = 0;
    if ([cell hitTestForEvent:hitEvent inRect:hitRect ofView:nil] != 5) return 1;
    cell.cellType = 1;
    if ([cell hitTestForEvent:hitEvent inRect:hitRect ofView:nil] != 1) return 1;
    NSRect insetRect = { { 9.5, 9.5 }, { 1.0, 1.0 } };
    if ([cell hitTestForEvent:hitEvent inRect:insetRect ofView:nil] != 0) return 1;
    cell.cellType = 3;
    if ([cell hitTestForEvent:hitEvent inRect:hitRect ofView:nil] != 5) return 1;
    if ([cell hitTestForEvent:nil inRect:hitRect ofView:nil] != 0) return 1;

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

    cell.stringValue = @"Archived";
    cell.state = -1;
    cell.highlighted = YES;
    cell.editable = YES;
    cell.enabled = NO;
    cell.selectable = NO;
    cell.bezeled = YES;
    cell.bordered = YES;
    cell.alignment = 5;
    NSCellTestCoder *coder = [[NSCellTestCoder alloc] init];
    [cell encodeWithCoder:coder];
    NSCell *decoded = [[NSCell alloc] initWithCoder:coder];
    if (![decoded.stringValue isEqualToString:@"Archived"] ||
        decoded.state != -1 || !decoded.isHighlighted ||
        !decoded.isEditable || decoded.isEnabled || decoded.isSelectable ||
        !decoded.isBezeled || !decoded.isBordered || decoded.alignment != 5) {
        return 1;
    }
    return 0;
}
