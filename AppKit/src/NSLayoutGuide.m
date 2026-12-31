// SPDX-License-Identifier: MIT
#import <AppKit/NSLayoutGuide.h>
#import <AppKit/NSView.h>
#import <Foundation/NSString.h>
#import <objc/message.h>
#import <objc/runtime.h>

@interface NSView (NSLayoutGuideConstraintAccess)
- (void)addConstraint:(id)constraint;
- (void)removeConstraint:(id)constraint;
- (NSArray *)constraints;
@end

@implementation NSLayoutGuide

- (instancetype)init
{
    self = [super init];
    if (self != nil) {
        _frame = NSZeroRect;
        _internalFrame = NSZeroRect;
    }
    return self;
}

- (NSView *)owningView
{
    return _owningView;
}

- (void)setOwningView:(NSView *)view
{
    if (_owningView == view)
        return;
    [self removeFromOwningView];
    _owningView = view;
}

- (NSString *)identifier
{
    return _identifier;
}

- (void)setIdentifier:(NSString *)identifier
{
    if (_identifier == identifier)
        return;
    _identifier = [identifier copy];
}

- (NSRect)frame
{
    return _frame;
}

- (NSRect)layoutFrame
{
    return _internalFrame;
}

- (NSRect)bounds
{
    return NSMakeRect(0.0, 0.0, _internalFrame.size.width,
                      _internalFrame.size.height);
}

- (void)setFrame:(NSRect)frame
{
    _frame = frame;
    _internalFrame = frame;
    _guideFlags |= (1U << 1);
}

- (void)removeFromOwningView
{
    NSView *view = _owningView;
    if (view == nil)
        return;

    SEL constraintsSelector = @selector(constraints);
    SEL removeSelector = @selector(removeConstraint:);
    if (![view respondsToSelector:constraintsSelector] ||
        ![view respondsToSelector:removeSelector]) {
        _owningView = nil;
        return;
    }

    NSArray *constraints = ((id (*)(id, SEL))objc_msgSend)(view,
                                                           constraintsSelector);
    for (id constraint in constraints) {
        id firstItem = nil;
        id secondItem = nil;
        if ([constraint respondsToSelector:@selector(firstItem)])
            firstItem = ((id (*)(id, SEL))objc_msgSend)(
                constraint, @selector(firstItem));
        if ([constraint respondsToSelector:@selector(secondItem)])
            secondItem = ((id (*)(id, SEL))objc_msgSend)(
                constraint, @selector(secondItem));
        if (firstItem == self || secondItem == self)
            ((void (*)(id, SEL, id))objc_msgSend)(view, removeSelector,
                                                  constraint);
    }
    _owningView = nil;
}

- (NSArray *)constraintsAffectingLayoutForOrientation:(NSInteger)orientation
{
    (void)orientation;
    // TODO: Query the owning view's layout engine when constraint support exists.
    return @[];
}

- (BOOL)hasAmbiguousLayout
{
    // TODO: Report ambiguity from the owning view's layout engine.
    return NO;
}

// TODO: Lazily construct NSLayoutAnchor objects once their Foundation API is
// available in this staged SDK; keep returning nil rather than duplicating it.
- (NSLayoutXAxisAnchor *)leadingAnchor { return _leading; }
- (NSLayoutXAxisAnchor *)trailingAnchor { return _trailing; }
- (NSLayoutXAxisAnchor *)leftAnchor { return _left; }
- (NSLayoutXAxisAnchor *)rightAnchor { return _right; }
- (NSLayoutYAxisAnchor *)topAnchor { return _top; }
- (NSLayoutYAxisAnchor *)bottomAnchor { return _bottom; }
- (NSLayoutDimension *)widthAnchor { return _width; }
- (NSLayoutDimension *)heightAnchor { return _height; }
- (NSLayoutXAxisAnchor *)centerXAnchor { return _centerX; }
- (NSLayoutYAxisAnchor *)centerYAnchor { return _centerY; }

@end
