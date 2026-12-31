// SPDX-License-Identifier: MIT
#import <AppKit/NSDrawerWindow.h>
#import <AppKit/NSDrawerFrame.h>
#import <AppKit/NSDrawer.h>

@implementation NSDrawerWindow
+ (Class)frameViewClassForStyleMask:(unsigned long long)mask { (void)mask; return [NSDrawerFrame class]; }
- (instancetype)initWithContentRect:(NSRect)rect styleMask:(NSWindowStyleMask)mask backing:(NSBackingStoreType)backing defer:(BOOL)defer drawer:(NSDrawer *)drawer
{
    if ((self = [super initWithContentRect:rect styleMask:mask backing:backing defer:defer]))
        _drawer = drawer;
    return self;
}
- (NSWindow *)_parentWindow { return _drawerParentWindow; }
- (void)_setParentWindow:(NSWindow *)window { _drawerParentWindow = window; }
- (BOOL)canBecomeKeyWindow { return YES; }
- (BOOL)canBecomeMainWindow { return NO; }
- (BOOL)isMovable { return NO; }
- (void)performClose:(id)sender { (void)sender; [_drawer close]; }
@end
