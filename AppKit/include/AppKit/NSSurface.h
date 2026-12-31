// SPDX-License-Identifier: MIT
#import <AppKit/NSView.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSGraphicsContext.h>

@interface NSSurface : NSObject {
@private
    NSView *_view;
    NSWindow *_window;
    NSRect _frame;
    unsigned int _surfaceID;
    unsigned int _backingStore;
    int _saveWeighting;
    NSGraphicsContext *_graphicsContext;
    _Atomic BOOL _focused;
    struct {
        unsigned int opaque:1;
        unsigned int orderedIn:1;
        unsigned int ordersOutWhileAlphaValueIsZero:1;
        unsigned int deferSync:1;
        unsigned int needsDisplay:1;
        unsigned int reserved:27;
    } _sFlags;
    int _lastScreenNumber;
    double _lastResolution;
    double _alphaValue;
}
@property (nonatomic, weak) NSView *view;
@property (nonatomic, weak) NSWindow *window;
@property NSRect frame;
@property (getter=isOpaque) BOOL opaque;
@property BOOL deferSync;
@property BOOL ordersOutWhileAlphaValueIsZero;
@property int saveWeighting;
@property double alphaValue;
@property (readonly) unsigned int surfaceID;
@property (readonly, getter=isFocused) BOOL focused;
@property (readonly) BOOL isOrderedIn;
@property (readonly) BOOL needsDisplay;
@property (readonly) BOOL hasBackingStore;
@property (readonly) NSGraphicsContext *graphicsContext;
- (NSScreen *)screen;
- (instancetype)initWithFrame:(NSRect)frame inWindow:(NSWindow *)window;
- (instancetype)initWithView:(NSView *)view;
- (NSRect)_currentSurfaceFrame;
- (BOOL)isVisible;
- (void)setNeedsDisplay;
- (void)displayIfNeeded;
- (void)clearBackingStore;
- (BOOL)lockFocusIfCanDraw;
- (void)lockFocus;
- (void)unlockFocus;
- (void)flush;
- (void)flushWithOptions:(NSUInteger)options;
- (void)orderFront;
- (void)orderBack;
- (void)orderOut;
- (void)orderSurface:(NSInteger)surface relativeTo:(id)object;
- (void)syncSurfaceResolution;
- (void)syncBackingStoreResolution;
- (void)syncSurfaceWantsExtendedDynamicRange;
- (void)syncToView:(BOOL)view;
- (void)syncToViewUnconditionally;
- (void)updateColorSpace;
- (void)updateOrderingForAlphaValue;
- (void)_disposeSurface;
- (void)_disposeBackingStore;
@end
