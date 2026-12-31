// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSView.h>

@class NSTableView;
@class NSMenu, NSEvent;

@interface NSTableHeaderView : NSView {
@private
    id _viewData;
    long long _pressedColumn;
    NSView *_backgroundView;
    unsigned int _drawsBackground:1;
    unsigned int _isColumnResizing:1;
    unsigned int _alignTitleWithDataCell:1;
    unsigned int _nextColumnAfterDrawnOneIsSelected:1;
    unsigned int _wantsTranslucency:1;
    unsigned int _addedBlurToClipView:1;
    unsigned int _usedNewHeight:1;
    long long _resizedColumn;
    __weak NSTableView *_tableView;
    long long _draggedColumn;
    id _headerDragImage;
    double _draggedDistance;
    unsigned int _showHandCursorFired:1;
    unsigned int _toolTipRectsDirty:1;
    signed char _skipDrawingSeparator;
}
- (instancetype)initWithFrame:(NSRect)frame;
@property (nonatomic, weak) NSTableView *tableView;
@property (nonatomic, readonly) NSInteger draggedColumn;
@property (nonatomic, readonly) double draggedDistance;
@property (nonatomic, readonly) NSInteger resizedColumn;
@property (nonatomic) BOOL drawsBackground;
- (NSInteger)columnAtPoint:(NSPoint)point;
- (NSRect)headerRectOfColumn:(NSInteger)column;
- (NSMenu *)menuForEvent:(NSEvent *)event;
- (void)mouseDown:(NSEvent *)event;
- (void)mouseDragged:(NSEvent *)event;
- (void)mouseUp:(NSEvent *)event;
- (void)drawRect:(NSRect)dirtyRect;
- (BOOL)isFlipped;
- (BOOL)isOpaque;
- (BOOL)mouseDownCanMoveWindow;
@end
