// SPDX-License-Identifier: MIT
#import <AppKit/NSStoryboard.h>
#import <AppKit/NSPopover.h>
#import <objc/message.h>

@implementation NSStoryboardPopoverSegueTemplate
- (NSView *)anchorView { return _anchorView; }
- (void)setAnchorView:(NSView *)value { _anchorView = value; }
- (long long)popoverBehavior { return _popoverBehavior; }
- (void)setPopoverBehavior:(long long)value { _popoverBehavior = value; }
- (unsigned long long)preferredEdge { return _preferredEdge; }
- (void)setPreferredEdge:(unsigned long long)value { _preferredEdge = value; }
- (signed char)hasFullSizeContent { return _hasFullSizeContent; }
- (void)setHasFullSizeContent:(signed char)value { _hasFullSizeContent = value; }
- (void)encodeWithCoder:(id)coder
{
    [super encodeWithCoder:coder]; [coder encodeObject:_anchorView forKey:@"NSAnchorView"];
    [coder encodeInt64:_popoverBehavior forKey:@"NSPopoverBehavior"];
    [coder encodeInt64:(int64_t)_preferredEdge forKey:@"NSPreferredEdge"];
    [coder encodeBool:_hasFullSizeContent forKey:@"NSHasFullSizeContent"];
}
- (instancetype)initWithCoder:(id)coder
{
    self = [super initWithCoder:coder];
    if (self) { _anchorView = [coder decodeObjectForKey:@"NSAnchorView"];
        _popoverBehavior = [coder decodeInt64ForKey:@"NSPopoverBehavior"];
        _preferredEdge = (unsigned long long)[coder decodeInt64ForKey:@"NSPreferredEdge"];
        _hasFullSizeContent = [coder decodeBoolForKey:@"NSHasFullSizeContent"]; }
    return self;
}
- (id)newDefaultPerformHandlerForSegue:(id)segue
{
    NSStoryboardSegue *storyboardSegue = (NSStoryboardSegue *)segue;
    id destination = storyboardSegue.destinationController;
    NSView *anchor = _anchorView;
    unsigned long long edge = _preferredEdge;
    long long behavior = _popoverBehavior;
    BOOL fullSize = _hasFullSizeContent != 0;
    return [^{ SEL selector = @selector(showRelativeToRect:ofView:preferredEdge:);
        if ([destination respondsToSelector:selector])
            ((void (*)(id, SEL, NSRect, id, unsigned long long))objc_msgSend)(
                destination, selector, anchor != nil ? anchor.bounds : NSZeroRect,
                anchor, edge);
        SEL behaviorSelector = sel_registerName("setBehavior:");
        if ([destination respondsToSelector:behaviorSelector])
            ((void (*)(id, SEL, long long))objc_msgSend)(destination,
                behaviorSelector, behavior);
        (void)fullSize; } copy];
}
@end
