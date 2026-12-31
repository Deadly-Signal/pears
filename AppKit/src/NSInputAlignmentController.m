// SPDX-License-Identifier: MIT
#import <AppKit/NSInputAlignmentController.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>
#import <string.h>

@implementation NSInputAlignmentController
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
    // TODO: Build and update alignment sessions from guide matches.
    (void)item;
    (void)filter;
    return nil;
}
- (id)checkAlignmentOfItem:(id<NSInputAlignmentItem>)item
{
    // TODO: Compute guide matches once session geometry is implemented.
    (void)item;
    return nil;
}
- (void)clearAlignmentStateForItem:(id<NSInputAlignmentItem>)item { (void)item; }
- (void)setAlignmentGuides:(NSArray<NSInputAlignmentGuide *> *)guides
             affectingItem:(id<NSInputAlignmentItem>)item
{
    (void)guides;
    (void)item;
}
@end
