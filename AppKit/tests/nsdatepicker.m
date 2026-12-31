// SPDX-License-Identifier: MIT
// DatePicker public value/configuration behavior; GUI presentation is not asserted.
#import <AppKit/NSDatePicker.h>

int main(void)
{
    NSDatePicker *picker =
        [[NSDatePicker alloc] initWithFrame:NSMakeRect(0.0, 0.0, 180.0, 28.0)];
    if (picker == nil || ![picker.cell isKindOfClass:[NSDatePickerCell class]])
        return 1;

    NSDate *minimum = [NSDate dateWithTimeIntervalSince1970:1000.0];
    NSDate *maximum = [NSDate dateWithTimeIntervalSince1970:2000.0];
    picker.minDate = minimum;
    picker.maxDate = maximum;
    picker.dateValue = [NSDate dateWithTimeIntervalSince1970:500.0];
    if ([picker.dateValue compare:minimum] != NSOrderedSame)
        return 2;
    picker.dateValue = [NSDate dateWithTimeIntervalSince1970:2500.0];
    if ([picker.dateValue compare:maximum] != NSOrderedSame)
        return 3;

    picker.datePickerStyle = NSTextFieldDatePickerStyle;
    picker.datePickerMode = NSRangeDateMode;
    picker.datePickerElements = NSYearMonthDayDatePickerElementFlag;
    picker.timeInterval = 90.0;
    if (picker.datePickerStyle != NSTextFieldDatePickerStyle ||
        picker.datePickerMode != NSRangeDateMode ||
        picker.datePickerElements != NSYearMonthDayDatePickerElementFlag ||
        picker.timeInterval != 90.0)
        return 4;
    if (picker.intrinsicContentSize.width <= 0.0 ||
        picker.intrinsicContentSize.height <= 0.0)
        return 5;
    return 0;
}
