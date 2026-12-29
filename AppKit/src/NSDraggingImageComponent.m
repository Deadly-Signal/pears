// SPDX-License-Identifier: MIT
#import <AppKit/NSDraggingImageComponent.h>

@implementation NSDraggingImageComponent

+ (instancetype)draggingImageComponentWithKey:(NSString *)key
{
    NSDraggingImageComponent *component = [[self alloc] init];
    component.key = key;
    return component;
}

- (instancetype)initWithKey:(NSString *)key
{
    self = [super init];
    if (self != nil)
        _key = [key copy];
    return self;
}

- (NSString *)key { return _key; }
- (void)setKey:(NSString *)key { _key = [key copy]; }
- (id)contents { return _contents; }
- (void)setContents:(id)contents { _contents = contents; }
- (NSRect)frame { return _frame; }
- (void)setFrame:(NSRect)frame { _frame = frame; }
- (id)image { return _contents; }
- (id (^)(void))animationKeyFrameBlock { return nil; }
- (NSString *)description
{
    return [NSString stringWithFormat:@"<NSDraggingImageComponent %@ %@>",
        _key, NSStringFromRect(_frame)];
}

// TODO: Resolve image-backed contents and CoreDrag animation providers.
@end
