// SPDX-License-Identifier: MIT
#import <AppKit/NSDatePickerFieldElementData.h>

@implementation _NSDatePickerFieldElementData
- (int)element { return _element; }
- (void)setElement:(int)value { _element = value; }
- (NSRect)frame { return _frame; }
- (void)setFrame:(NSRect)value { _frame = value; }
- (NSRect)textAreaRect { return _textAreaRect; }
- (void)setTextAreaRect:(NSRect)value { _textAreaRect = value; }
- (NSString *)dateFormat { return _dateFormat; }
- (void)setDateFormat:(NSString *)value { _dateFormat = value; }
- (NSString *)stringValue { return _stringValue; }
- (void)setStringValue:(NSString *)value { _stringValue = [value copy]; }
@end
