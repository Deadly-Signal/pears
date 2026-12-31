// SPDX-License-Identifier: MIT
#import <AppKit/NSLayoutGuide.h>
#import <AppKit/NSView.h>
#import <Foundation/NSMutableArray.h>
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
    // Constraints can be installed on a common ancestor rather than directly
    // on the guide's owning view. Visit the hierarchy before clearing the weak
    // owner so all references to this item are detached.
    for (NSView *container = view; container != nil; container = container.superview) {
        if (![container respondsToSelector:constraintsSelector] ||
            ![container respondsToSelector:removeSelector])
            continue;
        NSArray *constraints = ((id (*)(id, SEL))objc_msgSend)(
            container, constraintsSelector);
        for (id constraint in [constraints copy]) {
            id firstItem = nil;
            id secondItem = nil;
            if ([constraint respondsToSelector:@selector(firstItem)])
                firstItem = ((id (*)(id, SEL))objc_msgSend)(
                    constraint, @selector(firstItem));
            if ([constraint respondsToSelector:@selector(secondItem)])
                secondItem = ((id (*)(id, SEL))objc_msgSend)(
                    constraint, @selector(secondItem));
            if (firstItem == self || secondItem == self)
                ((void (*)(id, SEL, id))objc_msgSend)(container, removeSelector,
                                                      constraint);
        }
    }
    _owningView = nil;
}

- (NSArray *)constraintsAffectingLayoutForOrientation:(NSInteger)orientation
{
    if (orientation != 0 && orientation != 1)
        return @[];

    NSMutableArray *result = [[NSMutableArray alloc] init];
    NSView *view = _owningView;
    for (NSView *container = view; container != nil; container = container.superview) {
        if (![container respondsToSelector:@selector(constraints)])
            continue;
        NSArray *constraints = ((id (*)(id, SEL))objc_msgSend)(
            container, @selector(constraints));
        for (id constraint in constraints) {
            id firstItem = nil;
            id secondItem = nil;
            if ([constraint respondsToSelector:@selector(firstItem)])
                firstItem = ((id (*)(id, SEL))objc_msgSend)(
                    constraint, @selector(firstItem));
            if ([constraint respondsToSelector:@selector(secondItem)])
                secondItem = ((id (*)(id, SEL))objc_msgSend)(
                    constraint, @selector(secondItem));
            if ((firstItem != self && secondItem != self) ||
                [result indexOfObjectIdenticalTo:constraint] != NSNotFound)
                continue;
            NSInteger attribute = 0;
            NSInteger relatedAttribute = 0;
            SEL firstAttribute = @selector(firstAttribute);
            if ([constraint respondsToSelector:firstAttribute])
                attribute = ((NSInteger (*)(id, SEL))objc_msgSend)(
                    constraint, firstAttribute);
            SEL secondAttribute = @selector(secondAttribute);
            if ([constraint respondsToSelector:secondAttribute])
                relatedAttribute = ((NSInteger (*)(id, SEL))objc_msgSend)(
                    constraint, secondAttribute);
            BOOL horizontalAttribute = attribute == 1 || attribute == 2 ||
                attribute == 5 || attribute == 6 || attribute == 7 ||
                attribute == 9 || relatedAttribute == 1 ||
                relatedAttribute == 2 || relatedAttribute == 5 ||
                relatedAttribute == 6 || relatedAttribute == 7 ||
                relatedAttribute == 9;
            BOOL verticalAttribute = attribute == 3 || attribute == 4 ||
                attribute == 8 || attribute == 10 || attribute == 12 ||
                attribute == 13 || relatedAttribute == 3 ||
                relatedAttribute == 4 || relatedAttribute == 8 ||
                relatedAttribute == 10 || relatedAttribute == 12 ||
                relatedAttribute == 13;
            if ((orientation == 0 && horizontalAttribute) ||
                (orientation == 1 && verticalAttribute))
                [result addObject:constraint];
        }
    }
    return [result copy];
}

- (BOOL)hasAmbiguousLayout
{
    // NSLayoutGuide has no public ambiguity query on its owner. The staged
    // runtime does not expose its layout-engine variables, so claiming a
    // definitive answer here would be misleading.
    // TODO: Query ambiguity after guide variables are connected to the owning
    // view's layout engine; the current view API exposes neither solver state
    // nor guide variables, so this conservative fallback cannot determine it.
    return NO;
}

// TODO: Construct and cache guide anchors after NSLayoutAnchor and its concrete
// anchor classes are implemented; no compatible constructors exist yet.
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
