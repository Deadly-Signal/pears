// SPDX-License-Identifier: MIT
// Geometry and value-copy checks for private date-picker helper objects.
#import <AppKit/NSDatePickerCellSubfield.h>
#import <AppKit/NSDatePickerFieldElementData.h>
#import <AppKit/NSWindowDesktopIconRectInfo.h>

int main(void)
{
    NSRect frame = NSMakeRect(7.0, 11.0, 31.0, 19.0);
    _NSDatePickerCellSubfield *field =
        [[_NSDatePickerCellSubfield alloc] initWithElement:4 frame:frame
                                                dateFormat:@"MM" stringValue:@"06"];
    if (field.element != 4 || !NSEqualRects(field.frame, frame))
        return 1;
    _NSDatePickerCellSubfield *copy = [field copy];
    if (copy == field || ![copy.stringValue isEqualToString:@"06"])
        return 2;

    _NSDatePickerFieldElementData *data = [[_NSDatePickerFieldElementData alloc] init];
    data.element = 4;
    data.frame = frame;
    data.textAreaRect = NSMakeRect(8.0, 12.0, 29.0, 16.0);
    data.stringValue = @"06";
    if (data.element != 4 || !NSEqualRects(data.frame, frame) ||
        ![data.stringValue isEqualToString:@"06"])
        return 3;

    _NSWindowDesktopIconRectInfo *rects = [[_NSWindowDesktopIconRectInfo alloc] init];
    rects.iconRect = frame;
    rects.labelRect = NSMakeRect(2.0, 3.0, 40.0, 12.0);
    if (!NSEqualRects(rects.iconRect, frame) || rects.labelRect.size.width != 40.0)
        return 4;
    return 0;
}
