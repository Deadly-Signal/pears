// SPDX-License-Identifier: MIT
#import <AppKit/NSTextContainer.h>
#import <AppKit/NSLayoutManager.h>

@implementation NSTextContainer
- (instancetype)init
{
    return [self initWithSize:NSMakeSize(0.0, 0.0)];
}

- (instancetype)initWithSize:(NSSize)size
{
    self = [super init];
    if (self) {
        _containerSize = NSMakeSize(MAX(0.0, size.width), MAX(0.0, size.height));
        _lineFragmentPadding = 5.0;
        _exclusionPaths = @[];
    }
    return self;
}

- (NSSize)size { return _containerSize; }
- (NSSize)containerSize { return _containerSize; }
- (void)setSize:(NSSize)size { self.containerSize = size; }
- (void)setContainerSize:(NSSize)size
{
    size.width = MAX(0.0, size.width);
    size.height = MAX(0.0, size.height);
    if (NSEqualSizes(_containerSize, size))
        return;
    _containerSize = size;
    [_layoutManager textContainerChangedGeometry:self];
}
- (CGFloat)lineFragmentPadding { return _lineFragmentPadding; }
- (void)setLineFragmentPadding:(CGFloat)value
{
    value = MAX(0.0, value);
    if (_lineFragmentPadding == value)
        return;
    _lineFragmentPadding = value;
    [_layoutManager textContainerChangedGeometry:self];
}
- (BOOL)widthTracksTextView { return (_tcFlags & 1) != 0; }
- (void)setWidthTracksTextView:(BOOL)value { _tcFlags = (_tcFlags & ~1) | (value ? 1 : 0); }
- (BOOL)heightTracksTextView { return (_tcFlags & 2) != 0; }
- (void)setHeightTracksTextView:(BOOL)value { _tcFlags = (_tcFlags & ~2) | (value ? 2 : 0); }
- (NSTextView *)textView { return _textView; }
- (void)setTextView:(NSTextView *)view { _textView = view; }
- (NSLayoutManager *)layoutManager { return _layoutManager; }
- (void)setLayoutManager:(NSLayoutManager *)manager { _layoutManager = manager; }
- (NSArray *)exclusionPaths { return _exclusionPaths ?: @[]; }
- (void)setExclusionPaths:(NSArray *)paths
{
    _exclusionPaths = [paths copy] ?: @[];
    [_layoutManager textContainerChangedGeometry:self];
}
- (NSUInteger)maximumNumberOfLines { return _maximumNumberOfLines; }
- (void)setMaximumNumberOfLines:(NSUInteger)value { _maximumNumberOfLines = value; }
- (NSRect)lineFragmentRectForProposedRect:(NSRect)rect atIndex:(NSUInteger)index
                         writingDirection:(NSInteger)direction remainingRect:(NSRectPointer)remainingRect
{
    (void)index;
    (void)direction;
    if (remainingRect)
        *remainingRect = NSZeroRect;
    CGFloat padding = _lineFragmentPadding;
    rect.origin.x += padding;
    rect.size.width = MAX(0.0, rect.size.width - padding * 2.0);
    return rect;
}
- (NSRect)lineFragmentRectForProposedRect:(NSRect)rect atIndex:(NSUInteger)index userFlags:(BOOL *)flags
{
    if (flags)
        *flags = NO;
    return [self lineFragmentRectForProposedRect:rect atIndex:index
                               writingDirection:0 remainingRect:NULL];
}
@end
