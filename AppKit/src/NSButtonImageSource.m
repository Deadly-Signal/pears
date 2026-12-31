// SPDX-License-Identifier: MIT
#import <AppKit/NSButtonImageSource.h>
#import <AppKit/NSImage.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>
#import <Foundation/NSCoder.h>
#import <Foundation/NSValue.h>

static NSString *NSButtonImageSourceStateKey(NSButtonState state)
{
    return [NSString stringWithFormat:@"%lld:%d:%d:%d", state.value,
        (int)state.highlighted, (int)state.enabled, (int)state.selected];
}

@implementation NSButtonImageSource
+ (instancetype)buttonImageSourceWithName:(id)name
{
    NSButtonImageSource *source = [[self alloc] init];
    if (source != nil) {
        source->_buttonImages = [[NSMutableDictionary alloc] init];
        [source->_buttonImages setObject:name forKey:@"name"];
        NSImage *image = [NSImage imageNamed:name];
        source->_imageSize = image == nil ? NSZeroSize : image.size;
    }
    return source;
}
+ (instancetype)sharedCheckButtonSource { return [self buttonImageSourceWithName:@"NSSwitch"]; }
+ (instancetype)sharedRadioButtonSource { return [self buttonImageSourceWithName:@"NSRadioButton"]; }
+ (instancetype)sharedTriangleLeftButtonSource { return [self buttonImageSourceWithName:@"NSTriangleLeft"]; }
+ (instancetype)sharedTriangleRightButtonSource { return [self buttonImageSourceWithName:@"NSTriangleRight"]; }
- (instancetype)init
{
    self = [super init];
    if (self != nil)
        _buttonImages = [[NSMutableDictionary alloc] init];
    return self;
}
- (id)name { return [_buttonImages objectForKey:@"name"]; }
- (NSSize)imageSize { return _imageSize; }
- (NSImage *)imageForState:(NSButtonState)state
{
    NSImage *image = [_buttonImages objectForKey:NSButtonImageSourceStateKey(state)];
    if (image != nil)
        return image;
    id name = self.name;
    return name == nil ? nil : [NSImage imageNamed:name];
}
- (BOOL)useDisabledEffectForState:(NSButtonState)state { return !state.enabled; }
- (BOOL)useHighlightEffectForState:(NSButtonState)state { return state.highlighted != 0; }
- (id)copyWithZone:(NSZone *)zone
{
    NSButtonImageSource *copy = [[[self class] allocWithZone:zone] init];
    copy->_buttonImages = [_buttonImages mutableCopy];
    copy->_imageSize = _imageSize;
    copy->_focusRingImageSize = _focusRingImageSize;
    copy->_bisFlags = _bisFlags;
    return copy;
}
- (void)encodeWithCoder:(NSCoder *)coder
{
    [coder encodeObject:_buttonImages forKey:@"NSButtonImages"];
    [coder encodeObject:[NSValue valueWithSize:_imageSize] forKey:@"NSImageSize"];
    [coder encodeObject:[NSValue valueWithSize:_focusRingImageSize]
                 forKey:@"NSFocusRingImageSize"];
    [coder encodeBool:_bisFlags.hasAlpha forKey:@"NSHasAlpha"];
    [coder encodeBool:_bisFlags.fullEncoding forKey:@"NSFullEncoding"];
}
- (instancetype)initWithCoder:(NSCoder *)coder
{
    self = [self init];
    if (self != nil) {
        NSDictionary *images = [coder decodeObjectForKey:@"NSButtonImages"];
        if ([images isKindOfClass:[NSDictionary class]])
            _buttonImages = [images mutableCopy];
        _imageSize = [[coder decodeObjectForKey:@"NSImageSize"] sizeValue];
        _focusRingImageSize = [[coder decodeObjectForKey:@"NSFocusRingImageSize"] sizeValue];
        _bisFlags.hasAlpha = [coder decodeBoolForKey:@"NSHasAlpha"];
        _bisFlags.fullEncoding = [coder decodeBoolForKey:@"NSFullEncoding"];
    }
    return self;
}
@end
