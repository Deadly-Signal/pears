// SPDX-License-Identifier: MIT
#import <AppKit/NSDraggingImageComponent.h>
#include <math.h>

static NSRect NSDraggingImageComponentNormalizeRect(NSRect frame)
{
    if (!isfinite(frame.size.width) || frame.size.width < 0.0)
        frame.size.width = 0.0;
    if (!isfinite(frame.size.height) || frame.size.height < 0.0)
        frame.size.height = 0.0;
    return frame;
}

@interface NSObject (NSDraggingCoreDragComponentAccessors)
- (id)key;
- (id)contents;
@end

@implementation NSDraggingImageComponent

+ (instancetype)_imageComponentWithCoreDragComponent:(id)component
{
    return [[self alloc] _initWithCoreDragComponent:component];
}

+ (instancetype)draggingImageComponentWithKey:(NSString *)key
{
    return [[self alloc] initWithKey:key];
}

- (instancetype)_initWithCoreDragComponent:(id)component
{
    id key = component == nil ? nil : [component key];
    self = [self initWithKey:[key isKindOfClass:[NSString class]] ? key : nil];
    if (self == nil || component == nil)
        return self;

    self.contents = [component contents];
    return self;
}

- (instancetype)initWithKey:(NSString *)key
{
    self = [super init];
    if (self != nil)
        _key = [key copy];
    return self;
}

- (NSString *)key
{
    @synchronized (self) {
        return _key;
    }
}

- (void)setKey:(NSString *)key
{
    NSString *copiedKey = [key copy];
    @synchronized (self) {
        _key = copiedKey;
    }
}

- (id)contents
{
    @synchronized (self) {
        return _contents;
    }
}

- (void)setContents:(id)contents
{
    @synchronized (self) {
        _contents = contents;
    }
}
- (NSRect)frame
{
    @synchronized (self) {
        return _frame;
    }
}
- (void)setFrame:(NSRect)frame
{
    frame = NSDraggingImageComponentNormalizeRect(frame);
    @synchronized (self) {
        _frame = frame;
    }
}
- (id)image { return self.contents; }
- (id (^)(void))animationKeyFrameBlock { return nil; }
- (NSString *)description
{
    return [NSString stringWithFormat:@"<NSDraggingImageComponent %@ %@>",
        _key, NSStringFromRect(_frame)];
}
@end
