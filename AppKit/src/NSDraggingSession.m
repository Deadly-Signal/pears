// SPDX-License-Identifier: MIT
#import <AppKit/NSDraggingSession.h>
#import <AppKit/NSPasteboard.h>
#import <Foundation/NSValue.h>
#import <objc/runtime.h>

static char NSDraggingSessionLocationKey;
static char NSDraggingSessionFormationKey;
static char NSDraggingSessionSequenceKey;

@implementation NSDraggingSession
// TODO: Session construction and drag transport are owned by NSView's drag
// coordinator; this class currently exposes state only.
- (id)source { return _source; }
- (id)localContext { return _localContext; }
- (void)setLocalContext:(id)value { _localContext = value; }
- (NSPoint)startLocation { return _startLocation; }
- (void)setStartLocation:(NSPoint)value { _startLocation = value; }
- (NSPoint)draggingLocation
{
    NSValue *value = objc_getAssociatedObject(self, &NSDraggingSessionLocationKey);
    return value != nil ? [value pointValue] : _startLocation;
}
- (void)setDraggingLocation:(NSPoint)value
{
    objc_setAssociatedObject(self, &NSDraggingSessionLocationKey,
        [NSValue valueWithPoint:value], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (NSPoint)draggingImageOffset { return _offset; }
- (void)setDraggingImageOffset:(NSPoint)value { _offset = value; }
- (NSArray *)localItemObjects { return _localItemObjects; }
- (void)setLocalItemObjects:(NSArray *)value { _localItemObjects = [value copy]; }
- (long long)draggingFormation
{
    return [objc_getAssociatedObject(self, &NSDraggingSessionFormationKey) longLongValue];
}
- (void)setDraggingFormation:(long long)value
{
    objc_setAssociatedObject(self, &NSDraggingSessionFormationKey, @(value), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (signed char)animatesToStartingPositionsOnCancelOrFail { return _animatesOnCancelOrFail; }
- (void)setAnimatesToStartingPositionsOnCancelOrFail:(signed char)value { _animatesOnCancelOrFail = value != 0; }
- (NSPasteboard *)draggingPasteboard { return _pboard; }
- (long long)draggingSequenceNumber
{
    // TODO: Populate from the platform drag sequence when sessions are created.
    return [objc_getAssociatedObject(self, &NSDraggingSessionSequenceKey) longLongValue];
}
@end
