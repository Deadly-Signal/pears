// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSAccessibilityCustom.h>
@class NSTableColumn;
@interface NSTableViewCellProxy : NSAccessibilityProxy {
@protected
    NSTableColumn *_tableColumn;
    long long _row;
    Class _alternateParentClass;
    id _realElement;
}
+ (id)cellForRow:(long long)row column:(long long)column tableView:(id)view;
+ (id)cellForRow:(long long)row tableColumn:(NSTableColumn *)column;
- (instancetype)initWithRow:(long long)row column:(long long)column tableView:(id)view;
- (instancetype)initWithRow:(long long)row tableColumn:(NSTableColumn *)column;
- (long long)row;
- (long long)column;
- (id)tableView;
- (id)cellForProxy;
- (id)editor;
- (signed char)isBeingEdited;
- (id)realElement;
- (Class)alternateParentClass;
- (void)setAlternateParentClass:(Class)parentClass;
- (void)accessibilitySetValueAttribute:(id)value;
- (id)accessibilityBoundsForRangeAttributeForParameter:(id)parameter;
- (id)accessibilityChildrenAttribute;
- (id)accessibilityChildrenInNavigationOrderAttribute;
- (long long)accessibilityColumnIndex;
- (id)accessibilityCurrentEditor;
- (id)accessibilityCustomActions;
- (signed char)accessibilityIsFocusedAttributeSettable;
- (signed char)accessibilityIsValueAttributeSettable;
- (id)accessibilityParentAttribute;
- (id)accessibilityPositionAttribute;
- (void)accessibilitySetFocusedAttribute:(id)value;
- (id)accessibilitySizeAttribute;
- (void)_accessibilityPerformAction:(id)action;
- (void)_accessibilityPerformAction:(id)action withValue:(id)value;
- (void)_accessibilityPopUpButtonCellPressAction:(id)action;
- (void)_accessibilityShowMenu:(id)menu;
- (void)_sendDataSourceSetObjectValue:(id)value;
- (void)accessibilityPerformAction:(id)action;
- (NSPoint)accessibilityWindowPointForShowMenu;
@end
