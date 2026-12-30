// SPDX-License-Identifier: MIT
#import <AppKit/NSDraggingImageComponent.h>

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
- (NSRect)frame { return _frame; }
- (void)setFrame:(NSRect)frame { _frame = frame; }
- (id)image { return self.contents; }
- (id (^)(void))animationKeyFrameBlock { return nil; }
- (NSString *)description
{
    return [NSString stringWithFormat:@"<NSDraggingImageComponent %@ %@>",
        _key, NSStringFromRect(_frame)];
}
@end
