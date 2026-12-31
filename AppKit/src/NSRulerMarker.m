// SPDX-License-Identifier: MIT
#import <AppKit/NSRulerMarker.h>
#import <AppKit/NSImage.h>
#import <AppKit/NSRulerView.h>
#import <AppKit/NSView.h>
#import <Foundation/NSCoder.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>
static char NSRulerMarkerDragOffsetKey;

@interface NSRulerView (PearsRulerMarkerGeometry)
- (void)_markerGeometryDidChange;
- (void)_showAccessibilityMenuForMarker:(NSRulerMarker *)marker;
- (void)accessibilityPerformAction:(id)action;
@end

@implementation NSRulerMarker

- (instancetype)initWithRulerView:(NSRulerView *)ruler
                    markerLocation:(double)location
                             image:(NSImage *)image
                       imageOrigin:(NSPoint)origin
{
    self = [super init];
    if (self == nil)
        return nil;
    _ruler = ruler;
    _location = location;
    _image = image;
    _imageOrigin = origin;
    _rFlags.movable = 1;
    if (!isfinite(_location))
        _location = 0.0;
    return self;
}

- (NSRulerView *)ruler { return _ruler; }
- (double)markerLocation { return _location; }
- (void)setMarkerLocation:(double)location
{
    if (!isfinite(location) || _location == location)
        return;
    NSRulerView *ruler = _ruler;
    double oldLocation = _location;
    _location = location;
    if (ruler != nil) {
        BOOL horizontal = ruler.orientation == 0;
        NSRect bounds = ruler.bounds;
        NSRect dirty = horizontal ?
            NSMakeRect(fmin(oldLocation, location) - 12.0, bounds.origin.y,
                fabs(location - oldLocation) + 24.0, bounds.size.height) :
            NSMakeRect(bounds.origin.x, fmin(oldLocation, location) - 12.0,
                bounds.size.width, fabs(location - oldLocation) + 24.0);
        [ruler setNeedsDisplayInRect:dirty];
        [ruler _markerGeometryDidChange];
    }
}
- (NSImage *)image { return _image; }
- (void)setImage:(NSImage *)image
{
    if (_image == image)
        return;
    _image = image;
    [_ruler _markerGeometryDidChange];
}
- (NSPoint)imageOrigin { return _imageOrigin; }
- (void)setImageOrigin:(NSPoint)origin
{
    if (NSEqualPoints(_imageOrigin, origin))
        return;
    _imageOrigin = origin;
    [_ruler _markerGeometryDidChange];
}
- (signed char)isMovable { return (signed char)(_rFlags.movable != 0); }
- (void)setMovable:(signed char)value
{
    // These properties are boolean flags in Tahoe's packed _rFlags word.
    _rFlags.movable = value != 0;
}
- (signed char)isRemovable { return (signed char)(_rFlags.removable != 0); }
- (void)setRemovable:(signed char)value
{
    _rFlags.removable = value != 0;
}
- (signed char)isPinned { return (signed char)(_rFlags.pinned != 0); }
- (void)setPinned:(signed char)value
{
    _rFlags.pinned = value != 0;
}
- (signed char)isDragging { return _rFlags.dragging != 0; }
- (id)representedObject { return _representedObject; }
- (void)setRepresentedObject:(id<NSCopying>)object
{
    _representedObject = object;
}

- (NSRect)imageRectInRuler
{
    if (_ruler == nil || _image == nil)
        return NSZeroRect;
    NSSize size = _image.size;
    if (!isfinite(size.width) || !isfinite(size.height) ||
        size.width <= 0.0 || size.height <= 0.0)
        return NSZeroRect;
    /*
     * Tahoe starts the rectangle at imageOrigin. A non-flipped ruler moves it
     * upward by the image height; a flipped ruler keeps the supplied origin.
     */
    double y = _ruler.isFlipped ? _imageOrigin.y :
        _imageOrigin.y - size.height;
    return NSMakeRect(_imageOrigin.x, y, size.width, size.height);
}

- (double)thicknessRequiredInRuler
{
    if (_ruler == nil)
        return 0.0;
    BOOL horizontal = _ruler.orientation == 0;
    if (_image == nil)
        return horizontal ? 0.0 : _imageOrigin.x;
    if (_ruler.isFlipped)
        return horizontal ? _imageOrigin.y : _imageOrigin.x;
    NSSize size = _image.size;
    return horizontal ? size.height - _imageOrigin.y : size.width - _imageOrigin.x;
}

- (id)accessibilityRoleAttribute { return @"AXRulerMarker"; }
- (id)accessibilityValueAttribute { return @(_location); }
- (id)accessibilityLabelAttribute
{
    return _representedObject != nil ? [_representedObject description] :
        [NSString stringWithFormat:@"Ruler marker at %.4g", _location];
}
- (id)accessibilityPositionAttribute
{
    if (_ruler == nil)
        return [NSValue valueWithPoint:NSZeroPoint];
    return [NSValue valueWithPoint:_ruler.orientation == 0 ?
        NSMakePoint(_location, _ruler.baselineLocation) :
        NSMakePoint(_ruler.baselineLocation, _location)];
}
- (id)accessibilityParentAttribute { return _ruler; }
- (id)accessibilityActionNames
{
    return _rFlags.removable ? @[@"AXShowMenu", @"AXRemove"] : @[@"AXShowMenu"];
}
- (void)accessibilityPerformAction:(id)action
{
    if ([action isEqual:@"AXRemove"] && _rFlags.removable)
        [_ruler removeMarker:self];
    else if ([action isEqual:@"AXShowMenu"])
        [_ruler _showAccessibilityMenuForMarker:self];
}

- (signed char)trackMouse:(NSEvent *)event adding:(signed char)adding
{
    NSRulerView *ruler = _ruler;
    if (ruler == nil || event == nil)
        return 0;

    if (adding) {
        if (!_rFlags.movable || _rFlags.pinned)
            return 0;
        NSPoint point = [ruler convertPoint:event.locationInWindow fromView:nil];
        double pointerLocation = ruler.orientation == 0 ? point.x : point.y;
        double offset = pointerLocation - _location;
        if (isfinite(offset))
            objc_setAssociatedObject(self, &NSRulerMarkerDragOffsetKey,
                                     @(offset), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        else
            objc_setAssociatedObject(self, &NSRulerMarkerDragOffsetKey,
                                     nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        _rFlags.dragging = 1;
        return 1;
    }
    if (!_rFlags.dragging)
        return 0;

    NSEventType type = event.type;
    if (type == NSEventTypeLeftMouseUp) {
        _rFlags.dragging = 0;
        return 1;
    }
    if (type != NSEventTypeLeftMouseDragged && type != NSEventTypeMouseMoved)
        return 1;

    NSPoint point = [ruler convertPoint:event.locationInWindow fromView:nil];
    double location = ruler.orientation == 0 ? point.x : point.y;
    if (!isfinite(location))
        return 1;
    if (!_rFlags.pinned)
        self.markerLocation = location -
            [objc_getAssociatedObject(self, &NSRulerMarkerDragOffsetKey) doubleValue];
    [ruler setNeedsDisplay:YES];
    return 1;
}

- (void)drawRect:(NSRect)rect
{
    if (_image == nil || _ruler == nil)
        return;
    NSRect imageRect = self.imageRectInRuler;
    BOOL horizontal = _ruler.orientation == 0;
    double delta = _location - (horizontal ? NSMidX(imageRect) : NSMidY(imageRect));
    if (horizontal)
        imageRect.origin.x += delta;
    else
        imageRect.origin.y += delta;
    if (!NSIntersectsRect(imageRect, rect))
        return;
    [_image drawInRect:imageRect fromRect:NSZeroRect operation:2 fraction:1.0];
}

- (id)copyWithZone:(NSZone *)zone
{
    NSRulerMarker *copy = [[[self class] allocWithZone:zone]
        initWithRulerView:_ruler markerLocation:_location image:_image
        imageOrigin:_imageOrigin];
    copy->_rFlags.movable = _rFlags.movable;
    copy->_rFlags.removable = _rFlags.removable;
    copy->_rFlags.pinned = _rFlags.pinned;
    copy->_representedObject = _representedObject;
    return copy;
}

- (void)encodeWithCoder:(NSCoder *)coder
{
    [coder encodeObject:_image forKey:@"image"];
    [coder encodeDouble:_imageOrigin.x forKey:@"imageOrigin.x"];
    [coder encodeDouble:_imageOrigin.y forKey:@"imageOrigin.y"];
    [coder encodeObject:_representedObject forKey:@"representedObject"];
    [coder encodeDouble:_location forKey:@"markerLocation"];
    [coder encodeBool:_rFlags.movable forKey:@"movable"];
    [coder encodeBool:_rFlags.removable forKey:@"removable"];
    [coder encodeBool:_rFlags.pinned forKey:@"pinned"];
}

- (instancetype)initWithCoder:(NSCoder *)coder
{
    NSRulerMarker *marker = [self initWithRulerView:nil
        markerLocation:[coder decodeDoubleForKey:@"markerLocation"]
        image:[coder decodeObjectForKey:@"image"]
        imageOrigin:NSMakePoint([coder decodeDoubleForKey:@"imageOrigin.x"],
                                [coder decodeDoubleForKey:@"imageOrigin.y"])];
    if (marker != nil) {
        marker->_rFlags.movable = [coder decodeBoolForKey:@"movable"];
        marker->_rFlags.removable = [coder decodeBoolForKey:@"removable"];
        marker->_rFlags.pinned = [coder decodeBoolForKey:@"pinned"];
        marker->_representedObject = [coder decodeObjectForKey:@"representedObject"];
    }
    return marker;
}

@end
