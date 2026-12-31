// SPDX-License-Identifier: MIT
#import <AppKit/NSHMDDisplayLink.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSValue.h>

@implementation NSHMDIOSurfaceSession
- (instancetype)initWithDevice:(NSHMDDevice *)device error:(NSError **)error {
    self = [super init];
    if (self) {
        _device = device;
        _configuration = [[NSMutableDictionary alloc] init];
        if (error) *error = nil;
    }
    return self;
}
- (NSHMDDevice *)device { return _device; }
- (signed char)isValid {
    return _device.isAvailable && ![_configuration[@"invalidated"] boolValue];
}
- (void)invalidate {
    if ([_configuration[@"invalidated"] boolValue]) return;
    _hmd = NULL;
    _configuration[@"invalidated"] = @YES;
}
- (CGSize)drawableSize { return [_configuration[@"drawableSize"] sizeValue]; }
- (void)setDrawableSize:(CGSize)value { _configuration[@"drawableSize"] = [NSValue valueWithSize:value]; }
- (unsigned int)drawablePixelFormat { return [_configuration[@"pixelFormat"] unsignedIntValue]; }
- (void)setDrawablePixelFormat:(unsigned int)value { _configuration[@"pixelFormat"] = @(value); }
- (NSColorSpace *)drawableColorSpace { return _configuration[@"colorSpace"]; }
- (void)setDrawableColorSpace:(NSColorSpace *)value { if (value) _configuration[@"colorSpace"] = value; else [_configuration removeObjectForKey:@"colorSpace"]; }
- (CGSize)preferredDrawableSize { return CGSizeZero; }
- (CGSize)minDrawableSize { return CGSizeZero; }
- (CGSize)maxDrawableSize { return CGSizeZero; }
- (NSArray *)supportedDrawablePixelFormats { return @[]; }
- (unsigned int)preferredDrawablePixelFormat { return 0; }
- (unsigned int)preferredAcceleratorPort { return 0; }
- (signed char)isDrawableAvailable {
    // No drawable can be acquired without the private SLSHMD session backend.
    return 0;
}
- (id)nextDrawable {
    if (!self.isValid) return nil;
    // TODO: Allocate a drawable when the SLSHMD session factory is exposed by
    // the window-server SDK; no factory is declared in the current SDK.
    return nil;
}
- (id)displayLinkWithHandler:(id)handler {
    if (!self.isValid || handler == nil) return nil;
    // TODO: Register the handler when the SLSHMD display-link callback API is
    // exposed by the window-server SDK; no callback API is declared currently.
    return nil;
}
- (void)dealloc { [self invalidate]; }
@end
