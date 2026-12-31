// SPDX-License-Identifier: MIT
#import <AppKit/NSHMDDisplayLink.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>

static char PearsHMDDrawableSignpostKey;

@implementation NSHMDIOSurfaceDrawable
- (instancetype)initWithSession:(NSHMDIOSurfaceSession *)session SLSHMDDrawable:(struct _SLSHMDDrawable *)drawable {
    self = [super init];
    if (self) { _session = session; _drawable = drawable; }
    return self;
}
- (NSHMDIOSurfaceSession *)session { return _session; }
- (IOSurface *)IOSurface {
    // TODO: Wrap the backend-owned surface when the SLSHMD surface accessor is
    // linked; the opaque drawable layout is not public.
    return nil;
}
- (double)inputTimeStamp { return _inputTimestamp; }
- (void)setInputTimeStamp:(double)value { _inputTimestamp = value; }
- (unsigned long long)debugSignpost { return [objc_getAssociatedObject(self, &PearsHMDDrawableSignpostKey) unsignedLongLongValue]; }
- (void)setDebugSignpost:(unsigned long long)value {
    objc_setAssociatedObject(self, &PearsHMDDrawableSignpostKey, @(value), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (double)presentedTime { return _presentedTime; }
- (void)presentAtTimestamp:(double)timestamp {
    (void)timestamp;
    // A drawable cannot be presented after its session is invalidated.
    if (!_session.isValid) return;
    // TODO: Submit to SLSHMD and store its presentation timestamp when the
    // private presentation entry point is linked.
}
@end
