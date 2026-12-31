// SPDX-License-Identifier: MIT
// NSDatePickerCell value constraints and formatting configuration.
#import <AppKit/NSDatePickerCell.h>

int main(void)
{
    NSDatePickerCell *cell = [[NSDatePickerCell alloc] init];
    NSDate *minimum = [NSDate dateWithTimeIntervalSince1970:50.0];
    NSDate *maximum = [NSDate dateWithTimeIntervalSince1970:500.0];
    cell.minDate = minimum;
    cell.maxDate = maximum;
    cell.dateValue = [NSDate dateWithTimeIntervalSince1970:900.0];
    if ([cell.dateValue compare:maximum] != NSOrderedSame)
        return 1;

    cell.datePickerStyle = NSClockAndCalendarDatePickerStyle;
    cell.datePickerMode = NSRangeDateMode;
    cell.datePickerElements = NSHourMinuteDatePickerElementFlag |
                              NSTimeZoneDatePickerElementFlag;
    cell.timeInterval = 120.0;
    if (cell.datePickerStyle != NSClockAndCalendarDatePickerStyle ||
        cell.datePickerMode != NSRangeDateMode ||
        cell.timeInterval != 120.0)
        return 2;
    if (cell.stringValue.length == 0)
        return 3;
    return 0;
}
