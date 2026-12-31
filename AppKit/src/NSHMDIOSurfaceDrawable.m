// SPDX-License-Identifier: MIT
#import <AppKit/NSHMDDisplayLink.h>
#import <Foundation/NSNumber.h>
#include <math.h>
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
    // TODO: Resolve the IOSurface when the SLSHMD drawable accessor is exposed
    // by the window-server SDK; no accessor is declared in the current SDK.
    return nil;
}
- (double)inputTimeStamp { return _inputTimestamp; }
- (void)setInputTimeStamp:(double)value {
    if (isfinite(value)) _inputTimestamp = value;
}
- (unsigned long long)debugSignpost { return [objc_getAssociatedObject(self, &PearsHMDDrawableSignpostKey) unsignedLongLongValue]; }
- (void)setDebugSignpost:(unsigned long long)value {
    objc_setAssociatedObject(self, &PearsHMDDrawableSignpostKey, @(value), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (double)presentedTime { return _presentedTime; }
- (void)presentAtTimestamp:(double)timestamp {
    if (!_session.isValid || !isfinite(timestamp)) return;
    // TODO: Forward presentation and update presentedTime when the SLSHMD
    // presentation entry point is exposed by the window-server SDK.
}
@end
