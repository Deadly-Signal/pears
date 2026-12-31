// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSControl.h>
#import <AppKit/NSActionCell.h>

@interface NSLabelView : NSControl
@property unsigned long long imagePosition;
@property signed char allowsMultipleSelection;
- (void)drawRect:(NSRect)dirtyRect;
@end

@interface NSLabelViewCell : NSActionCell {
@private
    long long _selectedParts;
    long long _hoveredPart;
    unsigned long long _imagePosition;
    signed char _allowsMultipleSelection;
    long long _focusedPart;
}
@property (readonly) long long numParts;
@property long long diskLabelValues;
@property unsigned long long imagePosition;
@property signed char allowsMultipleSelection;
@property long long focusedPart;
@property long long hoveredPart;
- (void)drawInteriorWithFrame:(NSRect)frame inView:(id)view;
- (void)performClick:(id)sender;
- (id)accessibilityAttributeNames;
- (id)accessibilityChildrenAttribute;
- (id)accessibilityDescriptionOfChild:(id)child;
- (id)accessibilityFocusedUIElement;
- (id)accessibilityRoleAttribute;
- (id)accessibilityValueAttribute;
@end
