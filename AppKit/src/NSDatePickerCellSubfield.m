// SPDX-License-Identifier: MIT
#import <AppKit/NSDatePickerCellSubfield.h>

@implementation _NSDatePickerCellSubfield
- (instancetype)initWithElement:(int)element frame:(NSRect)frame
 dateFormat:(NSString *)format stringValue:(NSString *)value
{
    self = [super init];
    if (self != nil) {
        _element = element; _frame = frame;
        _dateFormat = [format copy]; _stringValue = [value copy];
    }
    return self;
}
- (int)element { return _element; }
- (NSRect)frame { return _frame; }
- (NSString *)dateFormat { return _dateFormat; }
- (NSString *)stringValue { return _stringValue; }
- (void)setStringValue:(NSString *)value { _stringValue = [value copy]; }
- (id)copyWithZone:(NSZone *)zone
{
    (void)zone;
    return [[self.class alloc] initWithElement:_element frame:_frame
                                    dateFormat:_dateFormat stringValue:_stringValue];
}
@end
