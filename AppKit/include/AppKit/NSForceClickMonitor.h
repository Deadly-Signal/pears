// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
#import <AppKit/NSEvent.h>
@interface NSForceClickMonitor : NSObject {
@protected
    long long _state;
    double _progress, _maxProgress, _allowableMovement;
    NSPoint _startLocation, _location;
    NSEvent *_startEvent;
    double _animationStartTime;
    __weak id _target;
    SEL _action;
    struct { unsigned int _firstEventProcessed:1, _reserved:31; } _flags;
}
@property long long state;
@property double progress;
@property double allowableMovement;
@property (weak) id target;
@property SEL action;
+ (signed char)_forceClickPossibleFromEvent:(NSEvent *)event respectUserPreferences:(signed char)preferences;
+ (void)_lookupStyleSettingDidChangeNotification:(id)notification;
+ (signed char)forceClickUserPreferencesEnabled;
- (instancetype)initWithEvent:(NSEvent *)event;
- (instancetype)_initWithEvent:(NSEvent *)event ignoreForceClickSystemPreferences:(signed char)preferences;
- (NSPoint)location;
- (void)sendEvent:(NSEvent *)event;
- (void)cancel;
- (void)firstMouseEvent:(NSEvent *)event;
- (void)mouseDown:(NSEvent *)event;
- (void)mouseDragged:(NSEvent *)event;
- (void)mouseUp:(NSEvent *)event;
- (void)pressureChangeWithEvent:(NSEvent *)event;
@end
