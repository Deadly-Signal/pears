// SPDX-License-Identifier: MIT
#import <AppKit/NSHMDDisplayLink.h>
#import <Foundation/NSMapTable.h>

@implementation NSHMDMetalSession
- (instancetype)initWithDevice:(NSHMDDevice *)device error:(NSError **)error {
    self = [super init];
    if (self) {
        _session = [[NSHMDIOSurfaceSession alloc] initWithDevice:device error:error];
        _strongTextures = nil;
        _weakTextures = [NSMapTable weakToWeakObjectsMapTable];
    }
    return self;
}
- (NSHMDDevice *)device { return _session.device; }
- (signed char)isValid { return _session.isValid; }
- (void)invalidate { [_session invalidate]; [_weakTextures removeAllObjects]; }
- (CGSize)drawableSize { return _session.drawableSize; }
- (void)setDrawableSize:(CGSize)value { _session.drawableSize = value; }
- (unsigned long long)drawablePixelFormat { return _session.drawablePixelFormat; }
- (void)setDrawablePixelFormat:(unsigned long long)value { _session.drawablePixelFormat = (unsigned int)value; }
- (NSColorSpace *)drawableColorSpace { return _session.drawableColorSpace; }
- (void)setDrawableColorSpace:(NSColorSpace *)value { _session.drawableColorSpace = value; }
- (unsigned long long)drawableTextureUsage { return _textureUsage; }
- (void)setDrawableTextureUsage:(unsigned long long)value { _textureUsage = value; }
- (CGSize)preferredDrawableSize { return _session.preferredDrawableSize; }
- (CGSize)minDrawableSize { return _session.minDrawableSize; }
- (CGSize)maxDrawableSize { return _session.maxDrawableSize; }
- (NSArray *)supportedDrawablePixelFormats { return _session.supportedDrawablePixelFormats; }
- (unsigned long long)preferredDrawablePixelFormat { return _session.preferredDrawablePixelFormat; }
- (id)metalDevice {
    // TODO: Return an MTLDevice after the private SLSHMD-to-Metal bridge is
    // linked; no device can be derived from the public session state.
    return nil;
}
- (signed char)isDrawableAvailable { return 0; }
- (id)nextDrawable {
    // TODO: Provide a Metal drawable after the private SLSHMD Metal factory is
    // linked; the session currently has no Metal device.
    return nil;
}
- (id)displayLinkWithHandler:(id)handler { return [_session displayLinkWithHandler:handler]; }
- (void)dealloc { [self invalidate]; }
@end
