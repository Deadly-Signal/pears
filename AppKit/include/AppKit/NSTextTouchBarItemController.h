// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>

@class NSTouchBarItem, NSColorPickerTouchBarItem, NSCustomTouchBarItem, NSPopoverTouchBarItem, NSGroupTouchBarItem;
@class NSViewController, NSButton, NSSegmentedControl, NSDictionary;
@protocol NSTextTouchBarItemControllerClient;

@interface NSTextTouchBarItemController : NSObject {
@private
    NSTouchBarItem *_colorPickerItem;
    NSTouchBarItem *_textStyleItem;
    NSTouchBarItem *_textAlignmentItem;
    NSTouchBarItem *_textListItem;
    NSTouchBarItem *_textFormatItem;
    unsigned long long _textStyleState;
    struct { unsigned int loaded:1; unsigned int narrowTextStyle:1; unsigned int unused:30; } _tcFlags;
    id<NSTextTouchBarItemControllerClient> _client;
    NSViewController *_textListViewController;
    NSButton *_colorPicker;
    NSSegmentedControl *_textStyle;
    NSButton *_textAlignment;
    NSSegmentedControl *_textAlignments;
    NSButton *_textList;
}
@property (retain) NSButton *colorPicker;
@property (retain) NSSegmentedControl *textStyle;
@property (retain) NSButton *textAlignment;
@property (retain) NSSegmentedControl *textAlignments;
@property (retain) NSButton *textList;
@property (readonly) NSColorPickerTouchBarItem *colorPickerItem;
@property (readonly) NSCustomTouchBarItem *textStyleItem;
@property (readonly) NSPopoverTouchBarItem *textAlignmentItem;
@property (readonly) NSPopoverTouchBarItem *textListItem;
@property (readonly) NSGroupTouchBarItem *textFormatItem;
@property (retain) NSViewController *textListViewController;
@property (readonly) NSViewController *effectiveTextListViewController;
@property id<NSTextTouchBarItemControllerClient> client;
@property BOOL usesNarrowTextStyleItem;
+ (id)nibForItems;
- (void)loadNib;
- (id)itemForIdentifier:(id)identifier;
- (void)setSelectedAttributes:(NSDictionary *)attributes isMultiple:(BOOL)multiple;
- (void)setSelectedAttributesWithEnumrator:(id)enumerator;
@end
