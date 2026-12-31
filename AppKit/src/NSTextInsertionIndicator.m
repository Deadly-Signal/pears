// SPDX-License-Identifier: MIT
#import <AppKit/NSTextInsertionIndicator.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSGraphics.h>
#import <objc/runtime.h>
@implementation NSTextInsertionIndicator
+ (BOOL)clipsToBounds { return YES; }
- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    if (self) {
        _displayMode = 0;
        _currentState = 0;
        _indicatorLayer = nil;
    }
    return self;
}
- (NSColor *)color { return _color; }
- (void)setColor:(NSColor *)color { _color = color; [self setNeedsDisplay:YES]; }
- (long long)displayMode { return _displayMode; }
- (void)setDisplayMode:(long long)mode { _displayMode = mode; [self updateCurrentState]; }
- (long long)automaticModeOptions { return _automaticModeOptions; }
- (void)setAutomaticModeOptions:(long long)options { _automaticModeOptions = options; [self updateCurrentState]; }
- (id)effectsViewInserter { return _effectsViewInserter; }
- (void)setEffectsViewInserter:(id)inserter { _effectsViewInserter = [inserter copy]; }
- (NSRect)indicatorRect { return self.bounds; }
- (void)updateIndicatorFrame { [self setNeedsDisplay:YES]; }
- (void)updateCurrentState { _currentState = (_displayMode == 0 || _isMoving || _isDictating || _disableBlinking) ? 1 : 0; [self setNeedsDisplay:YES]; }
- (void)updateSubstate { _substate = (unsigned long long)_currentState; }
- (void)cancelWaitTimer { _waitTimer = NULL; }
- (void)restartWaitTimer { _waitTimer = NULL; }
- (void)waitForTyping { [self updateCurrentState]; }
- (void)waitForDictation:(BOOL)dictation { _isDictating = dictation; [self updateCurrentState]; }
- (void)setMoving:(BOOL)moving { _isMoving = moving; [self updateCurrentState]; }
- (void)setDisableBlinking:(BOOL)disabled { _disableBlinking = disabled; [self updateCurrentState]; }
- (void)setShowsGlow:(BOOL)showsGlow { _showsGlow = showsGlow; }
- (BOOL)canUpdateState { return self.window != nil; }
- (BOOL)wantsUpdateLayer { return YES; }
- (void)updateLayer
{
    if (self.bounds.size.width <= 0 || self.bounds.size.height <= 0)
        return;
    NSColor *color = _currentState != 0
        ? (_color ?: [NSColor textColor]) : [NSColor clearColor];
    [color setFill];
    NSRectFill(self.bounds);
}
- (void)viewDidMoveToWindow { [super viewDidMoveToWindow]; [self updateCurrentState]; }
- (void)setFrame:(NSRect)frame { [super setFrame:frame]; [self updateIndicatorFrame]; }
- (void)dealloc { [self cancelWaitTimer]; }
@end
