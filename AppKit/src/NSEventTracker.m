// SPDX-License-Identifier: MIT
#import <AppKit/NSEventTracker.h>

@implementation NSEventTracker
- (NSEvent *)currentEvent { return _currentEvent; }
- (void)setCurrentEvent:(NSEvent *)event
{
    _currentEvent = event;
}
- (unsigned long long)deviceID { return _deviceID; }
- (void)setDeviceID:(unsigned long long)value { _deviceID = value; }
- (unsigned long long)phase { return _phase; }
- (void)setPhase:(unsigned long long)value { _phase = value; }
- (unsigned long long)modifierFlags { return _modifierFlags; }
- (void)setModifierFlags:(unsigned long long)value { _modifierFlags = value; }
- (signed char)wantsEventCoalescing { return _wantsEventCoalescing; }
- (void)setWantsEventCoalescing:(signed char)value { _wantsEventCoalescing = value != 0; }
- (signed char)wantsPeriodicCallbacks { return _wantsPeriodicCallbacks; }
- (void)setWantsPeriodicCallbacks:(signed char)value { _wantsPeriodicCallbacks = value != 0; }
- (signed char)wantsKeyboardEvents { return _wantsKeyboardEvents; }
- (void)setWantsKeyboardEvents:(signed char)value { _wantsKeyboardEvents = value != 0; }
- (void)trackEvent:(NSEvent *)event usingHandler:(void (^)(NSEvent *))handler
{
    self.currentEvent = event;
    if (event != nil) {
        _modifierFlags = event.modifierFlags;
        if (handler != nil) handler(event);
    }
}
@end

