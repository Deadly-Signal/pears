// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSView.h>
#import <Foundation/NSObject.h>
#import <Foundation/NSString.h>

@interface _NSDatePickerCellSubfield : NSObject <NSCopying> {
@private
    int _element;
    NSRect _frame;
    NSString *_dateFormat;
    NSString *_stringValue;
}
@property (readonly) int element;
@property (readonly) NSRect frame;
@property (readonly) NSString *dateFormat;
@property (copy) NSString *stringValue;
- (instancetype)initWithElement:(int)element frame:(NSRect)frame
 dateFormat:(NSString *)format stringValue:(NSString *)value;
@end
