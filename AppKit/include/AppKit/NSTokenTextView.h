// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSTextView.h>
#import <Foundation/NSCharacterSet.h>

@interface NSTokenTextView : NSTextView
+ (instancetype)tokenTextViewForWindow:(id)window;
+ (instancetype)trackingTokenTextView:(BOOL)tracking;
- (NSCharacterSet *)tokenizingCharacterSet;
- (NSRange)rangeForUserCompletion;
- (void)insertText:(id)text replacementRange:(NSRange)range;
@end
