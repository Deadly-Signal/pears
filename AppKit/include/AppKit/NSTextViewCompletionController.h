// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSRange.h>
#import <CoreGraphics/CGGeometry.h>

@class NSWindow, NSTableView, NSTextView, NSString, NSArray, NSEvent, NSNotification;

@interface NSTextViewCompletionController : NSObject {
@private
    NSWindow *_completionWindow;
    NSTableView *_tableView;
    NSWindow *_textViewWindow;
    NSTextView *_textView;
    NSRange _charRange;
    NSString *_originalString;
    long long _movement;
    NSArray *_completions;
    long long _textViewWindowNumber;
    void *_endDisplayNoComplete;
    NSEvent *_sessionTerminatingEvent;
}
+ (instancetype)sharedController;
- (id)currentTextView;
- (id)completionWindow;
- (void)displayCompletions:(NSArray *)completions forPartialWordRange:(NSRange)range originalString:(NSString *)string atPoint:(CGPoint)point forTextView:(NSTextView *)view;
- (void)displayCompletions:(NSArray *)completions indexOfSelectedItem:(long long)item forPartialWordRange:(NSRange)range originalString:(NSString *)string atPoint:(CGPoint)point forTextView:(NSTextView *)view;
- (void)endDisplay;
- (void)endDisplayAndComplete:(BOOL)complete;
- (void)endDisplayNoComplete;
- (void)endDisplayWithNotification:(NSNotification *)notification;
- (long long)numberOfRowsInTableView:(id)view;
- (id)sessionTerminatingEvent;
- (void)tableAction:(id)action;
- (id)tableView:(id)view objectValueForTableColumn:(id)column row:(long long)row;
- (void)tableViewSelectionDidChange:(NSNotification *)notification;
@end
