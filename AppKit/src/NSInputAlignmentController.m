// SPDX-License-Identifier: MIT
#import <AppKit/NSInputAlignmentController.h>
#import <AppKit/NSInputAlignmentControllerSession.h>
#import <AppKit/NSInputAlignmentMatch.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>
#import <string.h>

@implementation NSInputAlignmentController
- (id)_sessionForItem:(id<NSInputAlignmentItem>)item
{
    for (_NSInputAlignmentControllerSession *session in _sessions) {
        if (session.item == item)
            return session;
    }
    return nil;
}
- (id)_newSessionForItem:(id<NSInputAlignmentItem>)item
{
    if (item == nil)
        return nil;
    _NSInputAlignmentControllerSession *session =
        [[_NSInputAlignmentControllerSession alloc] initWithItem:item controller:self];
    [_sessions addObject:session];
    return session;
}
- (BOOL)_delegateShouldAlignOnMatch:(id)match
{
    id<NSInputAlignmentControllerDelegate> delegate = _delegate;
    SEL selector = @selector(inputAlignmentController:shouldAlignOnMatch:);
    return ![delegate respondsToSelector:selector]
        || [delegate inputAlignmentController:self shouldAlignOnMatch:match];
}
- (instancetype)init
{
    self = [super init];
    if (self)
        _sessions = [[NSMutableArray alloc] init];
    return self;
}
- (id<NSInputAlignmentControllerDelegate>)delegate { return _delegate; }
- (void)setDelegate:(id<NSInputAlignmentControllerDelegate>)delegate { _delegate = delegate; }
+ (NSPoint)alignmentDeltaFromMatches:(NSArray *)matches
{
    double x = 0.0;
    double y = 0.0;
    NSUInteger count = 0;
    for (id match in matches) {
        Ivar deltaIvar = class_getInstanceVariable([match class], "_delta");
        if (deltaIvar == NULL)
            continue;
        NSPoint delta;
        const char *bytes = (const char *)(__bridge const void *)match;
        memcpy(&delta, bytes + ivar_getOffset(deltaIvar), sizeof(delta));
        x += delta.x;
        y += delta.y;
        count++;
    }
    return count == 0 ? NSZeroPoint : NSMakePoint(x / (double)count, y / (double)count);
}
- (id)alignItem:(id<NSInputAlignmentItem>)item usingFilter:(id)filter
{
    _NSInputAlignmentControllerSession *session = [self _sessionForItem:item];
    if (session == nil)
        session = [self _newSessionForItem:item];
    NSMutableArray *acceptedMatches = [NSMutableArray array];
    for (id match in [session alignItemUsingFilter:filter]) {
        if ([self _delegateShouldAlignOnMatch:match])
            [acceptedMatches addObject:match];
    }
    return acceptedMatches;
}
- (id)checkAlignmentOfItem:(id<NSInputAlignmentItem>)item
{
    _NSInputAlignmentControllerSession *session = [self _sessionForItem:item];
    if (session == nil)
        return @[];
    NSMutableArray *acceptedMatches = [NSMutableArray array];
    for (id match in [session alignItemUsingFilter:nil]) {
        if ([self _delegateShouldAlignOnMatch:match])
            [acceptedMatches addObject:match];
    }
    return acceptedMatches;
}
- (void)clearAlignmentStateForItem:(id<NSInputAlignmentItem>)item
{
    _NSInputAlignmentControllerSession *session = [self _sessionForItem:item];
    if (session != nil)
        [_sessions removeObjectIdenticalTo:session];
}
- (void)setAlignmentGuides:(NSArray<NSInputAlignmentGuide *> *)guides
             affectingItem:(id<NSInputAlignmentItem>)item
{
    _NSInputAlignmentControllerSession *session = [self _sessionForItem:item];
    if (session == nil)
        session = [self _newSessionForItem:item];
    [session setAlignmentGuidesAffectingItem:guides ?: @[]];
}
@end
