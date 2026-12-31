// SPDX-License-Identifier: MIT
#import <AppKit/NSCGEventBuffer.h>
#import <objc/runtime.h>
static const void *NSCGEventBufferStateKey = &NSCGEventBufferStateKey;
@interface NSCGEventBufferState : NSObject
@property NSMutableArray *events;
@property dispatch_queue_t queue;
@property(copy) void (^block)(void);
@end
@implementation NSCGEventBufferState
- (instancetype)init { if ((self = [super init])) _events = [NSMutableArray array]; return self; }
@end
@implementation _NSCGEventBuffer
- (NSCGEventBufferState *)state {
    NSCGEventBufferState *s = objc_getAssociatedObject(self, NSCGEventBufferStateKey);
    if (!s) { s = [NSCGEventBufferState new]; objc_setAssociatedObject(self, NSCGEventBufferStateKey, s, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
    return s;
}
- (id)drainEvents:(char *)events { (void)events; NSArray *result = [self.state.events copy]; [self.state.events removeAllObjects]; return result; }
- (void)setDispatchQueue:(id)queue block:(void (^)(void))block { self.state.queue = (dispatch_queue_t)queue; self.state.block = block; }
@end
