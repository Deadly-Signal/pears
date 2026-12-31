// SPDX-License-Identifier: MIT
#import <AppKit/NSTextViewCompletionController.h>
#import <AppKit/NSTextViewCompletionWindow.h>
#import <AppKit/NSTextView.h>
#import <AppKit/NSTableView.h>
#import <AppKit/NSWindow.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSString.h>
#import <objc/message.h>

@implementation NSTextViewCompletionController
+ (instancetype)sharedController
{
    static NSTextViewCompletionController *controller;
    @synchronized(self) { if (!controller) controller = [[self alloc] init]; }
    return controller;
}
- (id)currentTextView { return _textView; }
- (id)completionWindow { return _completionWindow; }
- (void)_reloadWithCompletions:(NSArray *)completions { _completions = [completions copy]; }
- (void)_setupWindow
{
    if (!_completionWindow)
        _completionWindow = [[NSTextViewCompletionWindow alloc] initWithContentRect:NSMakeRect(0, 0, 240, 160) styleMask:0 backing:0 defer:YES];
}
- (void)_reflectSelection:(BOOL)selection { (void)selection; }
- (void)displayCompletions:(NSArray *)completions forPartialWordRange:(NSRange)range originalString:(NSString *)string atPoint:(CGPoint)point forTextView:(NSTextView *)view
{
    [self displayCompletions:completions indexOfSelectedItem:0 forPartialWordRange:range originalString:string atPoint:point forTextView:view];
}
- (void)displayCompletions:(NSArray *)completions indexOfSelectedItem:(long long)item forPartialWordRange:(NSRange)range originalString:(NSString *)string atPoint:(CGPoint)point forTextView:(NSTextView *)view
{
    if (!view || !completions || range.location > string.length || range.length > string.length - range.location) { [self endDisplay]; return; }
    _textView = view; _textViewWindow = [view window]; _charRange = range;
    _originalString = [string copy]; [self _reloadWithCompletions:completions]; _movement = item;
    [self _setupWindow];
    [_completionWindow setFrameOrigin:point];
    [_completionWindow orderFront:nil];
}
- (void)endDisplay
{
    [_completionWindow orderOut:nil];
    _textView = nil; _textViewWindow = nil; _originalString = nil; _completions = nil;
    _charRange = NSMakeRange(0, 0); _movement = 0;
}
- (void)endDisplayAndComplete:(BOOL)complete
{
    if (complete && _textView && _movement >= 0 && (NSUInteger)_movement < _completions.count) {
        id completion = [_completions objectAtIndex:(NSUInteger)_movement];
        SEL selector = sel_registerName("insertCompletion:forPartialWordRange:movement:isFinal:");
        if ([_textView respondsToSelector:selector])
            ((void (*)(id, SEL, id, NSRange, long long, BOOL))objc_msgSend)(_textView, selector, completion, _charRange, _movement, YES);
    }
    [self endDisplay];
}
- (void)endDisplayNoComplete { [self endDisplay]; }
- (void)endDisplayWithNotification:(NSNotification *)notification { (void)notification; [self endDisplay]; }
- (long long)numberOfRowsInTableView:(id)view { (void)view; return (long long)_completions.count; }
- (id)sessionTerminatingEvent { return _sessionTerminatingEvent; }
- (void)tableAction:(id)action
{
    (void)action;
    SEL selector = sel_registerName("selectedRow");
    if ([_tableView respondsToSelector:selector]) _movement = ((long long (*)(id, SEL))objc_msgSend)(_tableView, selector);
    [self endDisplayAndComplete:YES];
}
- (id)tableView:(id)view objectValueForTableColumn:(id)column row:(long long)row
{
    (void)view; (void)column;
    return row >= 0 && (NSUInteger)row < _completions.count ? [_completions objectAtIndex:(NSUInteger)row] : nil;
}
- (void)tableViewSelectionDidChange:(NSNotification *)notification
{
    (void)notification;
    SEL selector = sel_registerName("selectedRow");
    if ([_tableView respondsToSelector:selector]) {
        long long row = ((long long (*)(id, SEL))objc_msgSend)(
            _tableView, selector);
        _movement = row >= 0 && (NSUInteger)row < _completions.count ? row : -1;
    }
    if (_movement < 0 || _textView == nil || _completions.count == 0)
        return;
    id completion = [_completions objectAtIndex:(NSUInteger)_movement];
    SEL previewSelector = sel_registerName(
        "insertCompletion:forPartialWordRange:movement:isFinal:");
    if ([_textView respondsToSelector:previewSelector])
        ((void (*)(id, SEL, id, NSRange, long long, BOOL))objc_msgSend)(
            _textView, previewSelector, completion, _charRange, _movement, NO);
}
@end
