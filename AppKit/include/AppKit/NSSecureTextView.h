// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSTextView.h>
#import <AppKit/NSLayoutManager.h>
@interface NSSecureTextView : NSTextView <NSLayoutManagerDelegate> {
@private
    long long _outerTag;
    long long _innerTag;
    struct { unsigned int _secureInput:1; unsigned int _capsLockDown:1; unsigned int _numLockDown:1; unsigned int _invalidated:1; unsigned int _reserved:28; } _sdvFlags;
}
+ (instancetype)secureTextViewForWindow:(id)window;
- (void)enableSecureInput:(BOOL)enabled;
- (void)setRichText:(BOOL)richText;
- (void)setSelectable:(BOOL)selectable;
- (void)setImportsGraphics:(BOOL)importsGraphics;
- (void)copy:(id)sender;
- (BOOL)writeSelectionToPasteboard:(id)pasteboard type:(id)type;
- (NSArray *)writablePasteboardTypes;
- (void)getCapsLockRect:(NSRect *)capsLockRect numLockRect:(NSRect *)numLockRect;
@end
