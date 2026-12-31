// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSWindow.h>
@class NSDrawer;
@interface NSDrawerWindow : NSWindow {
@private
    NSDrawer *_drawer;             // Tahoe x86-64: 0x208
    NSWindow *_drawerParentWindow; // Tahoe x86-64: 0x210
}
+ (Class)frameViewClassForStyleMask:(unsigned long long)mask;
- (instancetype)initWithContentRect:(NSRect)rect styleMask:(NSWindowStyleMask)mask backing:(NSBackingStoreType)backing defer:(BOOL)defer drawer:(NSDrawer *)drawer;
- (NSWindow *)_parentWindow;
- (void)_setParentWindow:(NSWindow *)window;
- (BOOL)canBecomeKeyWindow;
- (BOOL)canBecomeMainWindow;
- (BOOL)isMovable;
- (void)performClose:(id)sender;
@end
