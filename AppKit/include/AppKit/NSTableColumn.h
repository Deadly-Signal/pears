// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSCoder.h>
#import <Foundation/NSString.h>

@class NSSortDescriptor, NSTableHeaderCell, NSTableView, NSCell;
typedef struct {
    double origin;
    double length;
} NSTableColumnCachedPosition;

// Tahoe x86-64 layout: 12 ivars, 112-byte instance.
@interface NSTableColumn : NSObject <NSCoding> {
@private
    __weak NSTableView *_tableView;
    id _identifier;
    double _width;
    NSSortDescriptor *_sortDescriptorPrototype;
    id _bindingAdaptor;
    NSString *_headerToolTip;
    NSTableColumnCachedPosition _cachedPosition;
    struct {
        unsigned int oldIsResizable : 1;
        unsigned int isEditable : 1;
        unsigned int resizedPostingDisableCount : 8;
        unsigned int canUseReorderResizeImageCache : 1;
        unsigned int autoResizingAllowed : 1;
        unsigned int userResizingAllowed : 1;
        unsigned int hidden : 1;
        unsigned int isOutlineTableColumn : 1;
    } _cFlags;
    double _minWidth;
    double _maxWidth;
    NSTableHeaderCell *_headerCell;
    NSCell *_dataCell;
}

- (instancetype)initWithIdentifier:(id)identifier;
@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, weak) NSTableView *tableView;
@property (nonatomic) double width;
@property (nonatomic) double minWidth;
@property (nonatomic) double maxWidth;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, retain) NSTableHeaderCell *headerCell;
@property (nonatomic, retain) NSCell *dataCell;
@property (nonatomic, getter=isEditable) signed char editable;
@property (nonatomic, copy) NSSortDescriptor *sortDescriptorPrototype;
@property (nonatomic) unsigned long long resizingMask;
@property (nonatomic, getter=isResizable) signed char resizable;
@property (nonatomic, copy) NSString *headerToolTip;
@property (nonatomic, getter=isHidden) signed char hidden;
- (NSCell *)dataCellForRow:(long long)row;
- (void)sizeToFit;
- (NSTableColumnCachedPosition)_cachedPosition;
- (void)_setCachedPosition:(NSTableColumnCachedPosition)position;
- (double)_outlineIndetantionSafeMinWidth;
- (id)userInterfaceItemIdentifier;
- (void)setUserInterfaceItemIdentifier:(id)identifier;
- (void)setAccessibilityIdentifier:(id)identifier;
- (instancetype)initWithCoder:(NSCoder *)coder;
- (void)encodeWithCoder:(NSCoder *)coder;
@end
