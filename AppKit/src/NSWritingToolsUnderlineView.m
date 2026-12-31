// SPDX-License-Identifier: MIT
#import <AppKit/NSWritingToolsUnderlineView.h>
#import <AppKit/NSBezierPath.h>
#import <AppKit/NSColor.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSUUID.h>
#import <objc/runtime.h>

@implementation NSWritingToolsUnderlineView
- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    if (self != nil)
        _fadeBeginTime = 0.0;
    return self;
}
- (signed char)isFlipped { return 1; }
- (NSBezierPath *)maskBezierPath { return _maskBezierPath; }
- (void)setMaskBezierPath:(NSBezierPath *)path
{
    if (_maskBezierPath == path) return;
    _maskBezierPath = path;
    [self setNeedsDisplay:YES];
}
- (NSView *)gradientSuperview { return _gradientSuperview; }
- (void)setGradientSuperview:(NSView *)view { _gradientSuperview = view; [self setNeedsDisplay:YES]; }
- (NSUUID *)suggestionUUID { return _suggestionUUID; }
- (void)setSuggestionUUID:(NSUUID *)uuid { _suggestionUUID = [uuid copy]; }
- (double)fadeBeginTime { return _fadeBeginTime; }
- (void)setFadeBeginTime:(double)value { _fadeBeginTime = value; }
- (signed char)_isSimpleRectangularPath:(NSBezierPath *)path
{
    if (path == nil || ![path respondsToSelector:@selector(isEmpty)] || path.isEmpty)
        return 0;
    // Without inspecting private path element storage, only treat a path with
    // a non-empty bounds as a usable rectangular-mask candidate.
    return !NSIsEmptyRect(path.bounds);
}
- (void)_getWritingToolsGradientColors:(id *)colors stops:(id *)stops
{
    if (colors != NULL) *colors = @[ [NSColor blueColor], [NSColor clearColor] ];
    if (stops != NULL) *stops = @[ @0.0, @1.0 ];
}
- (void)drawRect:(NSRect)dirtyRect
{
    (void)dirtyRect;
    if (_maskBezierPath == nil) return;
    [[NSColor blueColor] setFill];
    [_maskBezierPath fill];
}
- (void)animateToVisible:(signed char)visible withBeginTime:(double)time completionBlock:(id)completion
{
    _fadeBeginTime = time;
    self.hidden = !visible;
    [self setNeedsDisplay:YES];
    if (completion != nil) ((void (^)(void))completion)();
}
- (void)dealloc { _maskBezierPath = nil; _gradientSuperview = nil; _suggestionUUID = nil; }
@end
