// SPDX-License-Identifier: MIT
#import <AppKit/NSTouchBarRangeBackdropView.h>
#import <AppKit/NSEdgeInsets.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSTouchBarRangeView.h>
#import <objc/runtime.h>
@implementation NSTouchBarRangeBackdropView
- (instancetype)initWithFrame:(NSRect)frame { if ((self = [super initWithFrame:frame])) [self setWantsLayer:YES]; return self; }
- (NSTouchBarRangeView *)parentView { return _parentView; }
- (void)setParentView:(NSTouchBarRangeView *)view { _parentView = view; [self setNeedsDisplay:YES]; }
- (NSEdgeInsets)alignmentRectInsets { return NSEdgeInsetsMake(0, 0, 0, 0); }
- (NSSize)intrinsicContentSize { return self.parentView ? self.parentView.intrinsicContentSize : NSZeroSize; }
- (BOOL)wantsUpdateLayer { return YES; }
- (void)updateLayer { [self setNeedsDisplay:YES]; }
- (void)drawRect:(NSRect)rect { (void)rect; if (self.parentView.tintColor != nil) { [self.parentView.tintColor setFill]; NSRectFill(self.bounds); } }
- (void)_commonViewSetup { [self setWantsLayer:YES]; }
- (id)_coreUIDrawOptions { return nil; }
- (void)encodeWithCoder:(NSCoder *)coder { [coder encodeObject:self.parentView forKey:@"parentView"]; }
- (instancetype)initWithCoder:(NSCoder *)coder {
    if ((self = [self initWithFrame:NSZeroRect])) self.parentView = [coder decodeObjectForKey:@"parentView"];
    return self;
}
@end
