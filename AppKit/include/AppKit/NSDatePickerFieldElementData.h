// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSView.h>
#import <Foundation/NSObject.h>
#import <Foundation/NSString.h>

@interface _NSDatePickerFieldElementData : NSObject {
@private
    int _element;
    NSString *_stringValue;
    NSString *_dateFormat;
    NSRect _frame;
    NSRect _textAreaRect;
}
@property int element;
@property NSRect frame;
@property NSRect textAreaRect;
@property (retain) NSString *dateFormat;
@property (copy) NSString *stringValue;
@end
