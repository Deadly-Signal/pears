// SPDX-License-Identifier: MIT
#import <AppKit/NSCursor.h>
#import <Foundation/NSMutableArray.h>

static NSMutableArray<NSCursor *> *NSCursorStack;
static NSCursor *NSCursorCurrent;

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
    @synchronized(self) {
        return NSCursorCurrent ?: [self arrowCursor];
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

- (void)set
{
    @synchronized([NSCursor class]) {
        NSCursorCurrent = self;
    }
    // TODO: send cursor image and hotspot to WindowServer.
}

- (void)push
{
    @synchronized([NSCursor class]) {
        if (NSCursorStack == nil)
            NSCursorStack = [[NSMutableArray alloc] init];
        if (NSCursorCurrent != nil)
            [NSCursorStack addObject:NSCursorCurrent];
    }
    [self set];
}

- (void)pop
{
    @synchronized([NSCursor class]) {
        NSCursorCurrent = NSCursorStack.lastObject;
        if (NSCursorStack.count > 0)
            [NSCursorStack removeLastObject];
    }
    // TODO: restore the WindowServer cursor resource when popping.
}

@end
