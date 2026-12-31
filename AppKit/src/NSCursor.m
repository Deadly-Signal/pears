// SPDX-License-Identifier: MIT
#import <AppKit/NSCursor.h>
#import <Foundation/NSMutableArray.h>
#import <CoreGraphics/CGContext.h>
#import <CoreGraphics/CGBitmapContext.h>
#import <CoreGraphics/CGColorSpace.h>
#import <math.h>
#import <stdlib.h>
#import "window/ws_window_backend.h"

@interface NSImage (PearsCursorImage)
- (CGImageRef)pearsCGImageForCursor;
@end

static NSMutableArray<NSCursor *> *NSCursorStack;
static NSCursor *NSCursorCurrent;
static unsigned int NSCursorHideCount;
static signed char NSCursorHiddenUntilMouseMoves;

static int NSCursorWindowServerShapeForType(unsigned int cursorType)
{
    // TODO: supply Tahoe artwork for cursor types the WindowServer backend
    // cannot represent as one of its built-in shapes.
    switch (cursorType) {
    case 1: return 1; // I-beam
    case 2: return 3; // Crosshair
    case 3: return 2; // Pointing hand
    case 4: return 8; // Open hand
    case 5: return 9; // Closed hand
    default: return 0; // Arrow.
    }
}

static int NSCursorApply(NSCursor *cursor)
{
    NSImage *image = cursor.image;
    if (image == nil)
        return pears_ws_set_cursor_shape(0);

    CGImageRef cgImage = [image pearsCGImageForCursor];
    if (cgImage == NULL)
        return pears_ws_set_cursor_shape(0);
    size_t width = CGImageGetWidth(cgImage);
    size_t height = CGImageGetHeight(cgImage);
    if (width == 0 || height == 0 || width > 0x400 || height > 0x400 ||
        width > SIZE_MAX / 4 || height > SIZE_MAX / (width * 4)) {
        CGImageRelease(cgImage);
        return pears_ws_set_cursor_shape(0);
    }

    size_t rowBytes = width * 4;
    size_t byteCount = rowBytes * height;
    uint8_t *pixels = calloc(1, byteCount);
    if (pixels == NULL) {
        CGImageRelease(cgImage);
        return pears_ws_set_cursor_shape(0);
    }
    CGColorSpaceRef colorSpace = CGColorSpaceCreateDeviceRGB();
    CGContextRef context = colorSpace == NULL ? NULL :
        CGBitmapContextCreate(pixels, width, height, 8, rowBytes, colorSpace,
            kCGImageAlphaPremultipliedFirst | kCGBitmapByteOrder32Little);
    if (context != NULL) {
        // Flip the context so the first transmitted row is the image's top row.
        CGContextTranslateCTM(context, 0, (CGFloat)height);
        CGContextScaleCTM(context, 1, -1);
        CGContextDrawImage(context, CGRectMake(0, 0, width, height), cgImage);
    }

    NSSize size = image.size;
    if (!isfinite(size.width) || !isfinite(size.height) ||
        size.width <= 0.0 || size.height <= 0.0 ||
        size.width > 0x400 || size.height > 0x400)
        size = NSMakeSize((double)width, (double)height);
    NSPoint hotSpot = cursor.hotSpot;
    double hotX = isfinite(hotSpot.x) && hotSpot.x >= 0.0 ?
        hotSpot.x * (double)width / size.width : 0.0;
    double hotY = isfinite(hotSpot.y) && hotSpot.y >= 0.0 ?
        hotSpot.y * (double)height / size.height : 0.0;
    hotX = fmin(hotX, (double)(width - 1));
    hotY = fmin(hotY, (double)(height - 1));
    int result = context == NULL ? -1 :
        pears_ws_upload_cursor_image(pixels, (unsigned)width, (unsigned)height,
            size.width, size.height, hotX, hotY);
    if (context != NULL)
        CGContextRelease(context);
    if (colorSpace != NULL)
        CGColorSpaceRelease(colorSpace);
    free(pixels);
    CGImageRelease(cgImage);
    return result == 0 ? 0 : pears_ws_set_cursor_shape(0);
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
    static NSCursor *cursors[18];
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
+ (instancetype)contextualMenuCursor { return [self _cursorWithType:6]; }
+ (instancetype)disappearingItemCursor { return [self _cursorWithType:7]; }
+ (instancetype)dragCopyCursor { return [self _cursorWithType:8]; }
+ (instancetype)dragLinkCursor { return [self _cursorWithType:9]; }
+ (instancetype)operationNotAllowedCursor { return [self _cursorWithType:10]; }
+ (instancetype)resizeDownCursor { return [self _cursorWithType:11]; }
+ (instancetype)resizeLeftCursor { return [self _cursorWithType:12]; }
+ (instancetype)resizeLeftRightCursor { return [self _cursorWithType:13]; }
+ (instancetype)resizeRightCursor { return [self _cursorWithType:14]; }
+ (instancetype)resizeUpCursor { return [self _cursorWithType:15]; }
+ (instancetype)resizeUpDownCursor { return [self _cursorWithType:16]; }
+ (instancetype)IBeamForVerticalLayout { return [self _cursorWithType:17]; }
+ (instancetype)currentSystemCursor { return [self currentCursor]; }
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

- (instancetype)initWithCGImage:(CGImageRef)image hotSpot:(NSPoint)spot
{
    if (image == NULL)
        return nil;
    NSSize size = NSMakeSize((double)CGImageGetWidth(image),
                             (double)CGImageGetHeight(image));
    NSImage *cursorImage = [[NSImage alloc] initWithCGImage:image size:size];
    if (cursorImage == nil)
        return nil;
    return [self initWithImage:cursorImage hotSpot:spot];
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
        if (_imageToDisplay != nil || _image != nil)
            (void)NSCursorApply(self);
        else
            (void)pears_ws_set_cursor_shape(NSCursorWindowServerShapeForType(_flags.cursorType));
    }
}

- (NSCursor *)forceSet
{
    @synchronized([NSCursor class]) {
        if (_imageToDisplay != nil || _image != nil)
            (void)NSCursorApply(self);
        else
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
        if (_imageToDisplay != nil || _image != nil)
            (void)NSCursorApply(self);
        else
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
        if (NSCursorCurrent != nil &&
            (NSCursorCurrent->_imageToDisplay != nil ||
             NSCursorCurrent->_image != nil))
            (void)NSCursorApply(NSCursorCurrent);
        else
            (void)pears_ws_set_cursor_shape(NSCursorWindowServerShapeForType(
                NSCursorCurrent ? NSCursorCurrent->_flags.cursorType : 0));
    }
}

- (void)pop
{
    [[self class] pop];
}

@end
