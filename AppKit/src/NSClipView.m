// SPDX-License-Identifier: MIT
#import <AppKit/NSClipView.h>
#import <AppKit/NSScrollView.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSGraphics.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSScreen.h>
#import <Foundation/NSNotification.h>
#import <Foundation/NSValue.h>
#import <Foundation/NSMutableArray.h>
#import <dispatch/dispatch.h>
#import <objc/runtime.h>
#import <math.h>

@interface NSView (NSClipViewBoundsHandling)
- (void)_handleBoundsChangeForSubview:(NSView *)subview;
@end

static NSString * const NSClipViewFrameChangeNotification =
    @"NSViewFrameDidChangeNotification";
static NSString * const NSClipViewBoundsChangeNotification =
    @"NSViewBoundsDidChangeNotification";
static char NSClipViewAnimationGenerationKey;
static char NSClipViewAnimationTargetKey;
static char NSClipViewOverhangViewsKey;
static const int64_t NSClipViewAnimationStepNanoseconds = 16 * NSEC_PER_MSEC;
static const NSUInteger NSClipViewAnimationSteps = 12;

@interface NSClipViewOverhangView : NSView
@end

@implementation NSClipViewOverhangView
- (void)drawRect:(NSRect)dirtyRect
{
    NSRect bounds = self.bounds;
    double edge = fmin(NSWidth(bounds), NSHeight(bounds));
    if (edge <= 0.0)
        return;
    // Directional, low-contrast edge shading mirrors the native overhang
    // affordance while remaining appearance-neutral.
    double alpha = fmin(0.22, 5.0 / fmax(1.0, edge));
    [[NSColor colorWithCalibratedWhite:0.0 alpha:alpha] setFill];
    NSRectFillUsingOperation(dirtyRect, NSCompositeSourceOver);
}
@end

static NSPoint NSClipViewPointFromValue(NSValue *value, NSPoint fallback)
{
    if (value == nil)
        return fallback;
    NSPoint point = fallback;
    [value getValue:&point];
    return point;
}

static double NSClipViewFiniteNonnegative(double value)
{
    return isfinite(value) && value > 0.0 ? value : 0.0;
}
static NSRect NSClipViewRectFromEdges(NSRect rect, NSEdgeInsets insets)
{
    double left = NSClipViewFiniteNonnegative(insets.left);
    double right = NSClipViewFiniteNonnegative(insets.right);
    double top = NSClipViewFiniteNonnegative(insets.top);
    double bottom = NSClipViewFiniteNonnegative(insets.bottom);
    double width = fmax(0.0, rect.size.width - left - right);
    double height = fmax(0.0, rect.size.height - top - bottom);
    return NSMakeRect(rect.origin.x + left, rect.origin.y + bottom, width, height);
}

@implementation NSClipView

- (void)_finishAnimationGeneration:(unsigned long long)generation step:(NSUInteger)step
{
    NSNumber *storedGeneration = objc_getAssociatedObject(
        self, &NSClipViewAnimationGenerationKey);
    if (storedGeneration.unsignedLongLongValue != generation)
        return;
    NSPoint target = NSClipViewPointFromValue(
        objc_getAssociatedObject(self, &NSClipViewAnimationTargetKey),
        self.bounds.origin);
    if (step >= NSClipViewAnimationSteps) {
        [self setBoundsOrigin:target];
        _cvFlags.scrollInProgress = 0;
        void (^completion)(void) = __scrollCompletionHandler;
        __scrollCompletionHandler = nil;
        objc_setAssociatedObject(self, &NSClipViewAnimationTargetKey, nil,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        if (completion != nil)
            completion();
        return;
    }
    double fraction = (double)(step + 1) / (double)NSClipViewAnimationSteps;
    NSPoint current = self.bounds.origin;
    current.x += (target.x - current.x) * fraction;
    current.y += (target.y - current.y) * fraction;
    [self setBoundsOrigin:current];
    __weak NSClipView *weakClipView = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,
                                 NSClipViewAnimationStepNanoseconds),
                   dispatch_get_main_queue(), ^{
        NSClipView *clipView = weakClipView;
        if (clipView != nil)
            [clipView _finishAnimationGeneration:generation step:step + 1];
    });
}

- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    if (self) {
        _docRect = NSMakeRect(0, 0, 0, 0);
        _contentSize = frame.size;
        _automaticallyAdjustsContentInsets = YES;
        _cvFlags.automaticallyCalculateContentSize = YES;
        _cvFlags.drawsBackground = YES;
    }
    return self;
}

- (NSView *)documentView { return _docView; }

- (void)setDocumentView:(NSView *)documentView
{
    if (_docView == documentView)
        return;
    // Hold the old child until the hierarchy has released its owning reference.
    __attribute__((objc_precise_lifetime)) NSView *oldDocumentView = _docView;
    if (oldDocumentView.superview == self)
        [oldDocumentView removeFromSuperview];
    _docView = documentView;
    if (documentView) {
        // addSubview: safely transfers a view from any previous parent.
        if (documentView.superview != self)
            [self addSubview:documentView];
        _docRect = documentView.frame;
        _oldDocFrame = documentView.frame;
        if (_cvFlags.automaticallyCalculateContentSize)
            _contentSize = documentView.bounds.size;
        // NSClipView owns its document as a child and follows its frame
        // geometry. NSView posts these notifications on mutations; observing
        // only the current document avoids retaining stale children.
        [self _unregisterForDocumentGeometryChanges:oldDocumentView];
        [self _registerForDocumentGeometryChanges:documentView];
    } else {
        [self _unregisterForDocumentGeometryChanges:oldDocumentView];
        _docRect = NSMakeRect(0, 0, 0, 0);
        if (_cvFlags.automaticallyCalculateContentSize)
            _contentSize = NSMakeSize(0, 0);
    }
    (void)oldDocumentView;
    [self setBoundsOrigin:self.bounds.origin];
    [self setNeedsDisplay:YES];
}

- (void)_registerForDocumentGeometryChanges:(NSView *)documentView
{
    if (!documentView)
        return;
    NSNotificationCenter *center = [NSNotificationCenter defaultCenter];
    [center addObserver:self selector:@selector(_documentFrameDidChange:)
                   name:NSClipViewFrameChangeNotification object:documentView];
    [center addObserver:self selector:@selector(_documentBoundsDidChange:)
                   name:NSClipViewBoundsChangeNotification object:documentView];
}

- (void)_unregisterForDocumentGeometryChanges:(NSView *)documentView
{
    if (!documentView)
        return;
    NSNotificationCenter *center = [NSNotificationCenter defaultCenter];
    [center removeObserver:self name:NSClipViewFrameChangeNotification
                    object:documentView];
    [center removeObserver:self name:NSClipViewBoundsChangeNotification
                    object:documentView];
}

- (void)_documentFrameDidChange:(NSNotification *)notification
{
    if (notification.object != _docView)
        return;
    [self _reflectDocumentViewFrameChange];
}

- (void)_documentBoundsDidChange:(NSNotification *)notification
{
    if (notification.object != _docView)
        return;
    [self _reflectDocumentViewBoundsChange];
}

- (void)_reflectDocumentViewBoundsChange
{
    if (!_docView)
        return;
    if (_cvFlags.automaticallyCalculateContentSize)
        _contentSize = _docView.bounds.size;
    [self setBoundsOrigin:self.bounds.origin];
    [self setNeedsDisplay:YES];
    // NSScrollView uses this callback to refresh scroller state after the
    // document's coordinate bounds change independently of its frame.
    NSView *ancestor = self.superview;
    if ([ancestor respondsToSelector:@selector(_handleBoundsChangeForSubview:)])
        [ancestor _handleBoundsChangeForSubview:self];
}

- (void)_reflectDocumentViewFrameChange
{
    if (!_docView)
        return;
    NSRect currentFrame = _docView.frame;
    NSRect previousFrame = _oldDocFrame;
    NSPoint preservedOrigin = self.bounds.origin;
    // Keep the same document-space viewport point when the document is moved.
    // Size changes are handled by the existing bounds constraint below.
    if (isfinite(previousFrame.origin.x) && isfinite(previousFrame.origin.y) &&
        isfinite(currentFrame.origin.x) && isfinite(currentFrame.origin.y)) {
        preservedOrigin.x += currentFrame.origin.x - previousFrame.origin.x;
        preservedOrigin.y += currentFrame.origin.y - previousFrame.origin.y;
    }
    _docRect = currentFrame;
    _oldDocFrame = currentFrame;
    if (_cvFlags.automaticallyCalculateContentSize)
        _contentSize = _docView.bounds.size;
    [self setBoundsOrigin:preservedOrigin];
    [self setNeedsDisplay:YES];
}

- (void)dealloc
{
    [self _unregisterForDocumentGeometryChanges:_docView];
}

- (NSRect)documentRect
{
    // Tahoe uses the cached document rectangle when present; without a
    // document view it reports a zero-origin rectangle sized by contentSize.
    return _docView ? _docRect : NSMakeRect(0, 0, _contentSize.width,
                                            _contentSize.height);
}

- (NSRect)documentVisibleRect
{
    if (!_docView)
        return NSMakeRect(0, 0, 0, 0);
    NSRect bounds = self.bounds;
    if (!isfinite(bounds.origin.x))
        bounds.origin.x = 0.0;
    if (!isfinite(bounds.origin.y))
        bounds.origin.y = 0.0;
    bounds.size.width = NSClipViewFiniteNonnegative(bounds.size.width);
    bounds.size.height = NSClipViewFiniteNonnegative(bounds.size.height);
    NSRect documentVisible = NSClipViewRectFromEdges(bounds, _contentInsets);
    NSRect documentBounds = _docView.bounds;
    if (!_cvFlags.automaticallyCalculateContentSize)
        documentBounds.size = _contentSize;
    if (!isfinite(documentBounds.origin.x))
        documentBounds.origin.x = 0.0;
    if (!isfinite(documentBounds.origin.y))
        documentBounds.origin.y = 0.0;
    documentBounds.size.width =
        NSClipViewFiniteNonnegative(documentBounds.size.width);
    documentBounds.size.height =
        NSClipViewFiniteNonnegative(documentBounds.size.height);
    double minX = fmax(documentVisible.origin.x, documentBounds.origin.x);
    double minY = fmax(documentVisible.origin.y, documentBounds.origin.y);
    double maxX = fmin(NSMaxX(documentVisible), NSMaxX(documentBounds));
    double maxY = fmin(NSMaxY(documentVisible), NSMaxY(documentBounds));
    return NSMakeRect(minX, minY, fmax(0.0, maxX - minX),
                      fmax(0.0, maxY - minY));
}

- (NSEdgeInsets)contentInsets { return _contentInsets; }
- (NSEdgeInsets)contentInset { return _contentInsets; }
- (void)setContentInset:(NSEdgeInsets)insets
{
    self.contentInsets = insets;
}
- (void)setContentInsets:(NSEdgeInsets)insets
{
    NSEdgeInsets validated = {
        NSClipViewFiniteNonnegative(insets.top),
        NSClipViewFiniteNonnegative(insets.left),
        NSClipViewFiniteNonnegative(insets.bottom),
        NSClipViewFiniteNonnegative(insets.right)
    };
    if (_contentInsets.top == validated.top &&
        _contentInsets.left == validated.left &&
        _contentInsets.bottom == validated.bottom &&
        _contentInsets.right == validated.right)
        return;
    _contentInsets = validated;
    [self setBoundsOrigin:self.bounds.origin];
    [self setNeedsDisplay:YES];
}

- (NSPoint)scrollVelocity { return _scrollVelocity; }
- (void)setScrollVelocity:(NSPoint)velocity
{
    if (!isfinite(velocity.x))
        velocity.x = 0.0;
    if (!isfinite(velocity.y))
        velocity.y = 0.0;
    _scrollVelocity = velocity;
}

- (signed char)drawsContentShadow
{
    return _cvFlags.drawsContentShadow != 0;
}

- (void)setDrawsContentShadow:(signed char)draws
{
    if (_cvFlags.drawsContentShadow == (draws != 0))
        return;
    _cvFlags.drawsContentShadow = draws != 0;
    [self setNeedsDisplay:YES];
}

- (NSSize)contentSize
{
    if (_cvFlags.automaticallyCalculateContentSize && _docView != nil)
        return _docView.bounds.size;
    return _contentSize;
}
- (void)setContentSize:(NSSize)size
{
    _contentSize = NSMakeSize(NSClipViewFiniteNonnegative(size.width),
                              NSClipViewFiniteNonnegative(size.height));
    _cvFlags.automaticallyCalculateContentSize = NO;
    [self setBoundsOrigin:self.bounds.origin];
}

- (signed char)automaticallyAdjustsContentInsets
{
    return _automaticallyAdjustsContentInsets;
}
- (void)setAutomaticallyAdjustsContentInsets:(signed char)flag
{
    _automaticallyAdjustsContentInsets = flag != 0;
}
- (signed char)automaticallyCalculatesContentSize
{
    return _cvFlags.automaticallyCalculateContentSize;
}
- (void)setAutomaticallyCalculatesContentSize:(signed char)flag
{
    _cvFlags.automaticallyCalculateContentSize = flag != 0;
    if (flag && _docView)
        _contentSize = _docView.bounds.size;
    [self setBoundsOrigin:self.bounds.origin];
}
- (signed char)drawsBackground { return _cvFlags.drawsBackground; }
- (void)setDrawsBackground:(signed char)flag
{
    signed char drawsBackground = flag != 0;
    if (_cvFlags.drawsBackground == drawsBackground)
        return;
    _cvFlags.drawsBackground = drawsBackground;
    [self setNeedsDisplay:YES];
}
- (signed char)copiesOnScroll { return !_cvFlags.noCopyOnScroll; }
- (void)setCopiesOnScroll:(signed char)flag
{
    _cvFlags.noCopyOnScroll = flag == 0;
}

- (NSColor *)backgroundColor { return _backgroundColor; }
- (void)setBackgroundColor:(NSColor *)color
{
    if (_backgroundColor == color)
        return;
    _backgroundColor = color;
    if (_cvFlags.drawsBackground)
        [self setNeedsDisplay:YES];
}
- (NSCursor *)documentCursor { return _cursor; }
- (void)setDocumentCursor:(NSCursor *)cursor
{
    _cursor = cursor;
}

- (void)setBoundsOrigin:(NSPoint)origin
{
    NSRect bounds = self.bounds;
    if (!isfinite(origin.x))
        origin.x = bounds.origin.x;
    if (!isfinite(origin.y))
        origin.y = bounds.origin.y;
    bounds.origin = origin;
    if (bounds.origin.x == self.bounds.origin.x &&
        bounds.origin.y == self.bounds.origin.y)
        return;
    // The superclass performs bounds constraints, notifications, and display
    // invalidation. Route the proposed point through this class's public
    // constraint policy first so direct bounds changes match scroll requests.
    if (!_cvFlags.dontConstrainScroll)
        origin = [self constrainScrollPoint:origin];
    origin = [self _pixelAlignProposedScrollPosition:origin];
    [super setBoundsOrigin:origin];
    [self _selfBoundsChanged];
}

- (NSPoint)_pixelAlignProposedScrollPosition:(NSPoint)position
{
    if (!isfinite(position.x) || !isfinite(position.y))
        return self.bounds.origin;

    NSWindow *window = self.window;
    if (window == nil)
        return position;
    double scale = 1.0;
    NSScreen *screen = window.screen;
    if ([screen respondsToSelector:@selector(backingScaleFactor)]) {
        double candidate = screen.backingScaleFactor;
        if (isfinite(candidate) && candidate > 0.0)
            scale = candidate;
    }
    return NSMakePoint(round(position.x * scale) / scale,
                       round(position.y * scale) / scale);
}

- (void)_alignCoords
{
    NSPoint aligned = [self _pixelAlignProposedScrollPosition:self.bounds.origin];
    if (aligned.x != self.bounds.origin.x || aligned.y != self.bounds.origin.y)
        [self setBoundsOrigin:aligned];
}

- (signed char)_canAnimateScrolls
{
    return _cvFlags.canAnimateScrolls != 0;
}

- (void)_setCanAnimateScrolls:(signed char)flag
{
    _cvFlags.canAnimateScrolls = flag != 0;
}

- (signed char)_isAnimatingScroll
{
    return _cvFlags.scrollInProgress != 0;
}

- (NSPoint)_animatingScrollTargetOrigin
{
    return NSClipViewPointFromValue(
        objc_getAssociatedObject(self, &NSClipViewAnimationTargetKey),
        self.bounds.origin);
}

- (void)_setAnimationCompletionHandler:(void (^)(void))handler
{
    __scrollCompletionHandler = [handler copy];
}

- (void)_animatedScrollToPoint:(NSPoint)point
{
    point = [self constrainScrollPoint:point];
    point = [self _pixelAlignProposedScrollPosition:point];
    if (!_cvFlags.canAnimateScrolls ||
        (point.x == self.bounds.origin.x && point.y == self.bounds.origin.y)) {
        [self setBoundsOrigin:point];
        void (^completion)(void) = __scrollCompletionHandler;
        __scrollCompletionHandler = nil;
        if (completion != nil)
            completion();
        return;
    }

    NSNumber *previous = objc_getAssociatedObject(
        self, &NSClipViewAnimationGenerationKey);
    unsigned long long generation = previous.unsignedLongLongValue + 1;
    if (generation == 0)
        generation = 1;
    objc_setAssociatedObject(self, &NSClipViewAnimationGenerationKey,
                             @(generation), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &NSClipViewAnimationTargetKey,
                             [NSValue valueWithBytes:&point objCType:@encode(NSPoint)],
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    _cvFlags.scrollInProgress = 1;
    __weak NSClipView *weakClipView = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,
                                 NSClipViewAnimationStepNanoseconds),
                   dispatch_get_main_queue(), ^{
        NSClipView *clipView = weakClipView;
        if (clipView != nil)
            [clipView _finishAnimationGeneration:generation step:0];
    });
}

- (void)_updateOverhangSubviewsIfNeeded
{
    NSRect visible = NSClipViewRectFromEdges(self.bounds, _contentInsets);
    NSRect document = [self documentRect];
    NSMutableArray<NSView *> *overhangs = [NSMutableArray array];
    double left = fmax(0.0, NSMinX(document) - NSMinX(visible));
    double right = fmax(0.0, NSMaxX(visible) - NSMaxX(document));
    double bottom = fmax(0.0, NSMinY(document) - NSMinY(visible));
    double top = fmax(0.0, NSMaxY(visible) - NSMaxY(document));
    NSRect candidates[4] = {
        NSMakeRect(NSMinX(visible), NSMinY(visible), left, NSHeight(visible)),
        NSMakeRect(NSMaxX(document), NSMinY(visible), right, NSHeight(visible)),
        NSMakeRect(NSMinX(visible), NSMinY(visible), NSWidth(visible), bottom),
        NSMakeRect(NSMinX(visible), NSMaxY(document), NSWidth(visible), top)
    };
    NSArray *previousOverhangs = [self _overhangSubviews];
    for (NSUInteger index = 0; index < 4; index++) {
        NSRect rect = candidates[index];
        if (isfinite(rect.origin.x) && isfinite(rect.origin.y) &&
            isfinite(rect.size.width) && isfinite(rect.size.height) &&
            rect.size.width > 0.0 && rect.size.height > 0.0) {
            NSView *view = index < [previousOverhangs count] ?
                [previousOverhangs objectAtIndex:index] : nil;
            if (![view isKindOfClass:[NSClipViewOverhangView class]])
                view = [[NSClipViewOverhangView alloc] initWithFrame:rect];
            else
                [view setFrame:rect];
            if (view.superview != self)
                [self addSubview:view];
            [overhangs addObject:view];
        }
    }
    for (NSView *oldView in previousOverhangs) {
        if (![overhangs containsObject:oldView])
            [oldView removeFromSuperview];
    }
    objc_setAssociatedObject(self, &NSClipViewOverhangViewsKey, overhangs,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsDisplay:YES];
}

- (NSArray *)_overhangSubviews
{
    return objc_getAssociatedObject(self, &NSClipViewOverhangViewsKey) ?: @[];
}

- (void)_removeOverhangSubviewsIfNeeded
{
    for (NSView *view in [self _overhangSubviews])
        [view removeFromSuperview];
    objc_setAssociatedObject(self, &NSClipViewOverhangViewsKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsDisplay:YES];
}

- (void)_selfBoundsChanged
{
    if (_docView && _cvFlags.automaticallyCalculateContentSize)
        _contentSize = _docView.bounds.size;
    [self _pinDocRect];
    [self _updateOverhangSubviewsIfNeeded];
    NSView *ancestor = self.superview;
    if ([ancestor respondsToSelector:@selector(_handleBoundsChangeForSubview:)])
        [ancestor _handleBoundsChangeForSubview:self];
}

- (void)setFrame:(NSRect)frame
{
    NSSize oldSize = self.frame.size;
    [super setFrame:frame];
    if (oldSize.width != frame.size.width || oldSize.height != frame.size.height)
        [self setBoundsOrigin:self.bounds.origin];
}

- (void)setBoundsSize:(NSSize)size
{
    [super setBoundsSize:size];
    [self setBoundsOrigin:self.bounds.origin];
}

- (void)setFrameSize:(NSSize)size
{
    [super setFrameSize:size];
    [self setBoundsOrigin:self.bounds.origin];
}

- (void)drawRect:(NSRect)dirtyRect
{
    if (!_cvFlags.drawsBackground || !_backgroundColor)
        return;

    NSRect bounds = self.bounds;
    double minX = fmax(dirtyRect.origin.x, bounds.origin.x);
    double minY = fmax(dirtyRect.origin.y, bounds.origin.y);
    double maxX = fmin(NSMaxX(dirtyRect), NSMaxX(bounds));
    double maxY = fmin(NSMaxY(dirtyRect), NSMaxY(bounds));
    if (maxX <= minX || maxY <= minY)
        return;

    [_backgroundColor setFill];
    NSRectFillUsingOperation(NSMakeRect(minX, minY, maxX - minX,
                                        maxY - minY),
                             NSCompositeSourceOver);
}

- (NSRect)bounds
{
    return [super bounds];
}

- (void)scrollToPoint:(NSPoint)point
{
    [self setBoundsOrigin:[self constrainScrollPoint:point]];
    _cvFlags.reflectScroll = 1;
}

- (void)_immediateScrollToPoint:(NSPoint)point
{
    [self setBoundsOrigin:[self constrainScrollPoint:point]];
}

- (BOOL)_scrollTo:(NSPoint)point
{
    return [self _scrollTo:point animate:0];
}

- (BOOL)_scrollTo:(NSPoint)point animate:(signed char)animate
{
    if (!isfinite(point.x) || !isfinite(point.y))
        return NO;
    NSPoint oldOrigin = self.bounds.origin;
    NSPoint destination = [self constrainScrollPoint:point];
    destination = [self _pixelAlignProposedScrollPosition:destination];
    BOOL changesOrigin = oldOrigin.x != destination.x ||
                         oldOrigin.y != destination.y;
    if (!changesOrigin)
        return NO;
    if (animate)
        [self _animatedScrollToPoint:destination];
    else
        [self _immediateScrollToPoint:destination];
    return YES;
}

- (BOOL)autoscroll:(NSEvent *)event
{
    if (!event || !_docView)
        return NO;

    NSPoint pointer = self.window
        ? [self convertPoint:event.locationInWindow fromView:nil]
        : event.locationInWindow;
    NSRect bounds = self.bounds;
    NSRect viewport = NSClipViewRectFromEdges(bounds, _contentInsets);
    if (!isfinite(pointer.x) || !isfinite(pointer.y) ||
        !isfinite(viewport.size.width) || !isfinite(viewport.size.height) ||
        viewport.size.width <= 0.0 || viewport.size.height <= 0.0)
        return NO;

    // AppKit's edge autoscroll responds only when the drag pointer exits the
    // clip bounds. Use penetration depth to scale movement smoothly, with a
    // bounded step so a distant drag point cannot jump across the document.
    NSPoint proposed = bounds.origin;
    double horizontalLimit = fmax(1.0, fmin(32.0, viewport.size.width / 4.0));
    double verticalLimit = fmax(1.0, fmin(32.0, viewport.size.height / 4.0));
    if (pointer.x < viewport.origin.x) {
        double depth = fmin(horizontalLimit, viewport.origin.x - pointer.x);
        proposed.x -= fmax(1.0, depth * 0.5);
    } else if (pointer.x > NSMaxX(viewport)) {
        double depth = fmin(horizontalLimit, pointer.x - NSMaxX(viewport));
        proposed.x += fmax(1.0, depth * 0.5);
    }
    if (pointer.y < viewport.origin.y) {
        double depth = fmin(verticalLimit, viewport.origin.y - pointer.y);
        proposed.y -= fmax(1.0, depth * 0.5);
    } else if (pointer.y > NSMaxY(viewport)) {
        double depth = fmin(verticalLimit, pointer.y - NSMaxY(viewport));
        proposed.y += fmax(1.0, depth * 0.5);
    }

    NSPoint constrained = [self constrainScrollPoint:proposed];
    if (constrained.x == viewport.origin.x &&
        constrained.y == viewport.origin.y)
        return NO;
    [self scrollToPoint:constrained];
    return YES;
}

- (BOOL)scrollRectToVisible:(NSRect)rect
{
    if (!_docView || !isfinite(rect.origin.x) || !isfinite(rect.origin.y) ||
        !isfinite(rect.size.width) || !isfinite(rect.size.height) ||
        rect.size.width < 0.0 || rect.size.height < 0.0)
        return NO;

    NSRect target = rect;
    if (target.origin.x < _docView.bounds.origin.x ||
        target.origin.y < _docView.bounds.origin.y ||
        NSMaxX(target) > NSMaxX(_docView.bounds) ||
        NSMaxY(target) > NSMaxY(_docView.bounds))
        target = [_docView convertRect:target toView:self];

    NSRect visible = NSClipViewRectFromEdges(self.bounds, _contentInsets);
    NSPoint origin = self.bounds.origin;
    if (target.origin.x < visible.origin.x)
        origin.x = target.origin.x - _contentInsets.left;
    else if (NSMaxX(target) > NSMaxX(visible))
        origin.x += NSMaxX(target) - NSMaxX(visible);
    if (target.origin.y < visible.origin.y)
        origin.y = target.origin.y - _contentInsets.bottom;
    else if (NSMaxY(target) > NSMaxY(visible))
        origin.y += NSMaxY(target) - NSMaxY(visible);

    if (origin.x == self.bounds.origin.x && origin.y == self.bounds.origin.y)
        return NO;
    [self scrollToPoint:origin];
    return YES;
}

- (void)_pinDocRect
{
    if (!_docView)
        return;

    NSRect bounds = self.bounds;
    NSRect documentBounds = _docView.bounds;
    if (!isfinite(bounds.size.width) || bounds.size.width < 0.0)
        bounds.size.width = 0.0;
    if (!isfinite(bounds.size.height) || bounds.size.height < 0.0)
        bounds.size.height = 0.0;
    if (!isfinite(documentBounds.origin.x))
        documentBounds.origin.x = 0.0;
    if (!isfinite(documentBounds.origin.y))
        documentBounds.origin.y = 0.0;
    if (!isfinite(documentBounds.size.width) || documentBounds.size.width < 0.0)
        documentBounds.size.width = 0.0;
    if (!isfinite(documentBounds.size.height) ||
        documentBounds.size.height < 0.0)
        documentBounds.size.height = 0.0;

    double maxX = documentBounds.origin.x + documentBounds.size.width;
    double maxY = documentBounds.origin.y + documentBounds.size.height;
    NSRect pinned = NSMakeRect(bounds.origin.x, bounds.origin.y,
                               bounds.size.width, bounds.size.height);

    // Keep the document rectangle rooted at its visible leading edge, but
    // extend it to cover a viewport larger than the document.
    if (pinned.origin.x < documentBounds.origin.x)
        pinned.origin.x = documentBounds.origin.x;
    if (pinned.origin.y < documentBounds.origin.y)
        pinned.origin.y = documentBounds.origin.y;
    pinned.size.width = fmax(0.0, maxX - pinned.origin.x);
    pinned.size.height = fmax(0.0, maxY - pinned.origin.y);
    if (pinned.size.width < bounds.size.width) {
        pinned.size.width = bounds.size.width;
        NSView *ancestor = self.superview;
        while (ancestor && ![ancestor isKindOfClass:[NSScrollView class]])
            ancestor = ancestor.superview;
        if (ancestor && _cvFlags.documentViewAlignment != 0 &&
            [(NSScrollView *)ancestor isFlipped])
            pinned.origin.x -= bounds.size.width - (maxX - pinned.origin.x);
    }
    if (pinned.size.height < bounds.size.height)
        pinned.size.height = bounds.size.height;
    _docRect = pinned;
}

- (NSPoint)constrainScrollPoint:(NSPoint)point
{
    NSRect bounds = self.bounds;
    NSRect document = [self documentRect];
    NSSize viewport = bounds.size;

    if (!isfinite(point.x))
        point.x = bounds.origin.x;
    if (!isfinite(point.y))
        point.y = bounds.origin.y;
    if (!isfinite(viewport.width) || viewport.width < 0.0)
        viewport.width = 0.0;
    if (!isfinite(viewport.height) || viewport.height < 0.0)
        viewport.height = 0.0;
    if (!isfinite(document.origin.x))
        document.origin.x = 0.0;
    if (!isfinite(document.origin.y))
        document.origin.y = 0.0;
    if (!isfinite(document.size.width) || document.size.width < 0.0)
        document.size.width = 0.0;
    if (!isfinite(document.size.height) || document.size.height < 0.0)
        document.size.height = 0.0;

    // Tahoe's alignment nibble enables per-axis boundary correction. A
    // viewport that overlaps the document may overhang; one wholly outside
    // it is moved back to the nearest edge. The default alignment (zero)
    // intentionally leaves scrolling unconstrained.
    if ((_cvFlags.documentViewAlignment & 0x0f) != 0) {
        if (point.x + viewport.width < document.origin.x)
            point.x = document.origin.x - viewport.width;
        else if (point.x > NSMaxX(document))
            point.x = NSMaxX(document);
        if (point.y + viewport.height < document.origin.y)
            point.y = document.origin.y - viewport.height;
        else if (point.y > NSMaxY(document))
            point.y = NSMaxY(document);
    }
    return point;
}

- (NSRect)constrainBoundsRect:(NSRect)rect
{
    NSRect current = self.bounds;
    if (!isfinite(rect.origin.x))
        rect.origin.x = current.origin.x;
    if (!isfinite(rect.origin.y))
        rect.origin.y = current.origin.y;
    if (!isfinite(rect.size.width) || rect.size.width < 0.0)
        rect.size.width = 0.0;
    if (!isfinite(rect.size.height) || rect.size.height < 0.0)
        rect.size.height = 0.0;

    // The bounds constraint adjusts only the proposed origin. Its size is
    // retained, allowing resize-driven bounds changes to remain independent
    // from the document's scroll limits.
    NSPoint origin = [self constrainScrollPoint:rect.origin];
    rect.origin = origin;
    return rect;
}

- (void)_setDocumentViewAlignment:(unsigned long long)alignment
{
    _cvFlags.documentViewAlignment = (unsigned int)(alignment & 0x0f);
}

- (void)_setDontConstrainScroll:(signed char)flag
{
    _cvFlags.dontConstrainScroll = flag != 0;
}

- (signed char)_shouldDontConstrainScroll
{
    return _cvFlags.dontConstrainScroll != 0;
}

- (void)scrollWheel:(NSEvent *)event
{
    if (event == nil || event.type != NSEventTypeScrollWheel) {
        [super scrollWheel:event];
        return;
    }

    // Scroll phase and momentum state belong to NSScrollView. Keep the event
    // intact so the live-scroll notification bracket sees the same phase
    // sequence that arrived at the clip view.
    for (NSView *ancestor = self.superview; ancestor != nil;
         ancestor = ancestor.superview) {
        if ([ancestor isKindOfClass:[NSScrollView class]]) {
            [(NSScrollView *)ancestor scrollWheel:event];
            return;
        }
    }
    [super scrollWheel:event];
}

@end
