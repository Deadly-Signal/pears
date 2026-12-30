// SPDX-License-Identifier: MIT
#import <AppKit/NSCursor.h>
#import <Foundation/NSMutableArray.h>
#import "window/ws_window_backend.h"

static NSMutableArray<NSCursor *> *NSCursorStack;
static NSCursor *NSCursorCurrent;
static unsigned int NSCursorHideCount;
static signed char NSCursorHiddenUntilMouseMoves;

static int NSCursorWindowServerShapeForType(unsigned int cursorType)
{
    switch (cursorType) {
    case 1: return 1; // I-beam
    case 2: return 3; // Crosshair
    case 3: return 2; // Pointing hand
    case 4: return 8; // Open hand
    case 5: return 9; // Closed hand
    default: return 0; // Arrow or an image-backed cursor without upload support.
    }
}

@implementation NSCursor

+ (instancetype)arrowCursor
{
    static NSCursor *cursor = nil;
    @synchronized(self) {
        if (cursor == nil)
            cursor = [[self alloc] init];
        return cursor;
    }
}

+ (instancetype)_cursorWithType:(unsigned int)type
{
    static NSCursor *cursors[6];
    if (type >= sizeof(cursors) / sizeof(cursors[0]))
        return [self arrowCursor];
    @synchronized(self) {
        if (cursors[type] == nil) {
            NSCursor *cursor = [[self alloc] init];
            cursor->_flags.cursorType = type;
            cursors[type] = cursor;
        }
        return cursors[type];
    }
}

+ (instancetype)IBeamCursor { return [self _cursorWithType:1]; }
+ (instancetype)crosshairCursor { return [self _cursorWithType:2]; }
+ (instancetype)pointingHandCursor { return [self _cursorWithType:3]; }
+ (instancetype)openHandCursor { return [self _cursorWithType:4]; }
+ (instancetype)closedHandCursor { return [self _cursorWithType:5]; }
+ (instancetype)currentCursor
{
    @synchronized([NSCursor class]) {
        return NSCursorCurrent ?: [self arrowCursor];
    }
}

+ (void)hide
{
    @synchronized([NSCursor class]) {
        ++NSCursorHideCount;
    }
}

+ (void)unhide
{
    @synchronized([NSCursor class]) {
        if (NSCursorHideCount != 0)
            --NSCursorHideCount;
    }
}

+ (void)setHiddenUntilMouseMoves:(signed char)moves
{
    @synchronized([NSCursor class]) {
        NSCursorHiddenUntilMouseMoves = moves != 0;
    }
}

+ (signed char)_isHidden
{
    @synchronized([NSCursor class]) {
        return NSCursorHideCount != 0 || NSCursorHiddenUntilMouseMoves;
    }
}

+ (void)_markMouseMoved
{
    @synchronized([NSCursor class]) {
        NSCursorHiddenUntilMouseMoves = 0;
    }
}

- (instancetype)init
{
    self = [super init];
    if (self != nil) {
        _hotSpot = NSMakePoint(0.0, 0.0);
        _flags = (typeof(_flags)){0};
    }
    return self;
}

- (instancetype)initWithImage:(NSImage *)image hotSpot:(NSPoint)spot
{
    self = [self init];
    if (self != nil) {
        _image = image;
        _imageToDisplay = image;
        _hotSpot = spot;
    }
    return self;
}

- (NSImage *)image { return _imageToDisplay ?: _image; }
- (NSPoint)hotSpot { return _hotSpot; }
- (signed char)isSetOnMouseEntered { return (signed char)_flags.onMouseEntered; }
- (signed char)isSetOnMouseExited { return (signed char)_flags.onMouseExited; }
- (void)setOnMouseEntered:(signed char)entered { _flags.onMouseEntered = entered != 0; }
- (void)setOnMouseExited:(signed char)exited { _flags.onMouseExited = exited != 0; }

- (void)mouseEntered:(id)event
{
    (void)event;
    if (_flags.onMouseEntered)
        [self set];
}

- (void)mouseExited:(id)event
{
    (void)event;
    if (_flags.onMouseExited)
        [self set];
}

- (void)set
{
    @synchronized([NSCursor class]) {
        NSCursorCurrent = self;
        (void)pears_ws_set_cursor_shape(NSCursorWindowServerShapeForType(_flags.cursorType));
    }
}

- (NSCursor *)forceSet
{
    @synchronized([NSCursor class]) {
        (void)pears_ws_set_cursor_shape(NSCursorWindowServerShapeForType(_flags.cursorType));
    }
    return self;
}

- (void)push
{
    @synchronized([NSCursor class]) {
        if (NSCursorStack == nil)
            NSCursorStack = [[NSMutableArray alloc] init];
        [NSCursorStack addObject:NSCursorCurrent ?: [NSCursor arrowCursor]];
        NSCursorCurrent = self;
        (void)pears_ws_set_cursor_shape(NSCursorWindowServerShapeForType(_flags.cursorType));
    }
}

+ (void)pop
{
    @synchronized([NSCursor class]) {
        if (NSCursorStack.count == 0)
            return;
        NSCursorCurrent = NSCursorStack.lastObject;
        [NSCursorStack removeLastObject];
        (void)pears_ws_set_cursor_shape(NSCursorWindowServerShapeForType(
            NSCursorCurrent ? NSCursorCurrent->_flags.cursorType : 0));
    }
}

- (void)pop
{
    [[self class] pop];
}

@end
