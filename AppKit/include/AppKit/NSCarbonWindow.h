// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSWindow.h>
#import <AppKit/NSEvent.h>

@interface NSCarbonWindow : NSWindow {
@private
    void *_windowRef;
    signed char _windowRefIsOwned;
    void *_handleEventUPP;
    void *_eventHandler;
    signed char _passingCarbonWindowActivationEvents;
    signed char _forceNotKeyWindowForInputContext;
    signed char _handlingCarbonWindowActivationEvents;
    unsigned int _cwFlags;
}
+ (Class)frameViewClassForStyleMask:(unsigned long long)mask;
- (instancetype)initWithContentRect:(NSRect)rect styleMask:(unsigned long long)mask
                            backing:(unsigned long long)backing defer:(signed char)defer;
- (instancetype)initWithCarbonWindowRef:(void *)ref takingOwnership:(signed char)ownership;
- (instancetype)initWithCarbonWindowRef:(void *)ref takingOwnership:(signed char)ownership
                       disableOrdering:(signed char)ordering;
@property (nonatomic) unsigned int cwFlags;
@property (nonatomic, readonly) void *windowRef;
- (signed char)_hasWindowRef;
- (signed char)_managesWindowRef;
- (signed char)canBecomeKeyWindow;
- (signed char)canBecomeMainWindow;
- (signed char)worksWhenModal;
- (void)setLevel:(long long)level;
- (void)setStyleMask:(unsigned long long)mask;
- (void)sendEvent:(NSEvent *)event;
- (void)sendSuperEvent:(id)event;
- (void)display;
- (void)becomeKeyWindow;
- (void)resignKeyWindow;
@end
