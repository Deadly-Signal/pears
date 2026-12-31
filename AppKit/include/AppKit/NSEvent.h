// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
#import <Foundation/NSGeometry.h>

@class NSWindow;
@class NSDictionary;
@class NSGraphicsContext;
@class NSSet;
@class NSTouchDevice;
@class NSString;
@protocol NSViewRoot;
struct __CGEvent;

typedef NS_ENUM(NSUInteger, NSEventType) {
    NSEventTypeKeyDown = 10,
    NSEventTypeKeyUp = 11,
    NSEventTypeFlagsChanged = 12,
    NSEventTypeMouseMoved = 5,
    NSEventTypeLeftMouseDown = 1,
    NSEventTypeLeftMouseUp = 2,
    NSEventTypeLeftMouseDragged = 6,
    NSEventTypeMouseEntered = 8,
    NSEventTypeMouseExited = 9,
    NSEventTypeAppKitDefined = 13,
    NSEventTypeSystemDefined = 14,
    NSEventTypeApplicationDefined = 15,
    NSEventTypePeriodic = 16,
    NSEventTypeCursorUpdate = 17,
    NSEventTypeRightMouseDown = 3,
    NSEventTypeRightMouseUp = 4,
    NSEventTypeRightMouseDragged = 7,
    NSEventTypeOtherMouseDown = 25,
    NSEventTypeOtherMouseUp = 26,
    NSEventTypeOtherMouseDragged = 27,
    NSEventTypeScrollWheel = 22,
    NSEventTypeMagnify = 30,
    NSEventTypeRotate = 18,
    NSEventTypeSwipe = 31,
    NSEventTypeBeginGesture = 19,
    NSEventTypeEndGesture = 20,
    NSEventTypeTabletPoint = 23,
    NSEventTypeTabletProximity = 24,
    NSEventTypePressure = 34,
};

typedef NSUInteger NSEventModifierFlags;
typedef unsigned long long NSEventMask;
typedef unsigned long long NSEventPhase;
enum {
    NSEventPhaseNone = 0,
    NSEventPhaseBegan = 1ULL << 0,
    NSEventPhaseStationary = 1ULL << 1,
    NSEventPhaseChanged = 1ULL << 2,
    NSEventPhaseEnded = 1ULL << 3,
    NSEventPhaseCancelled = 1ULL << 4,
    NSEventPhaseMayBegin = 1ULL << 5,
};
enum { NSEventMaskAny = (unsigned long long)-1 };
enum {
    // AppKit's device-independent modifier flags occupy the high 16 bits.
    // Keep device-specific state out of this public mask.
    NSEventModifierFlagDeviceIndependentFlagsMask = 0xffff0000UL,
    NSEventModifierFlagCapsLock = 1UL << 16,
    NSEventModifierFlagShift = 1UL << 17,
    NSEventModifierFlagControl = 1UL << 18,
    NSEventModifierFlagOption = 1UL << 19,
    NSEventModifierFlagCommand = 1UL << 20,
    NSEventModifierFlagNumericPad = 1UL << 21,
    NSEventModifierFlagHelp = 1UL << 22,
    NSEventModifierFlagFunction = 1UL << 23,
};

// Tahoe 26 x86-64h instance storage. PearOS-only transport state is associated
// out of line so this declared object extent remains 0xb8 bytes.
@interface NSEvent : NSObject
{
@protected
    NSPoint _location;                 // 0x08, 0x10
    unsigned int _modifierFlags;       // 0x18, 0x04
    __weak NSWindow *_window;          // 0x20, 0x08
    long long _windowNumber;           // 0x28, 0x08
    union {                            // 0x30, 0x38
        struct {
            int eventNumber;
            int clickCount;
            float pressure;
            double deltaX;
            double deltaY;
            int subtype;
            short buttonNumber;
            short reserved1;
            int reserved2[3];
        } mouse;
        struct {
            NSString *keys;
            NSString *unmodKeys;
            unsigned short keyCode;
            signed char isARepeat;
            int eventFlags;
            int reserved[5];
        } key;
        struct {
            int eventNumber;
            long long trackingNumber;
            void *userData;
            int reserved[6];
        } tracking;
        struct {
            double deltaX;
            double deltaY;
            double deltaZ;
            short subtype;
            short reserved1;
            int reserved2[6];
        } scrollWheel;
        struct { double deltaX, deltaY, deltaZ; int reserved[7]; } axisGesture;
        struct {
            short subtype;
            signed char gestureEnded;
            signed char reserved;
            int value;
            float percentage;
            int reserved2[7];
        } miscGesture;
        struct { int subtype; long long data1, data2; int reserved[6]; } misc;
        int tabletPointData[14];
        int tabletProximityData[14];
    } _data;
    void *_eventRef;                   // 0x68, 0x08
    unsigned long long _type;          // 0x70, 0x08
    double _timestamp;                 // 0x78, 0x08
    id<NSViewRoot> _viewRoot;          // 0x80, 0x08
    NSGraphicsContext *_context;       // 0x88, 0x08
    struct __CGEvent *_cgEventRef;     // 0x90, 0x08
    NSSet *_touches;                   // 0x98, 0x08
    long long _touchContextId;         // 0xa0, 0x08
    NSTouchDevice *_touchDevice;       // 0xa8, 0x08
    NSDictionary *_previousCoalescedTouches; // 0xb0, 0x08
}
@property (nonatomic, readonly) NSEventType type;
@property (nonatomic, readonly) long long clickCount;
@property (nonatomic, readonly, weak) NSWindow *window;
@property (nonatomic, readonly) long long windowNumber;
@property (nonatomic, readonly) long long eventNumber;
@property (nonatomic, readonly) unsigned short keyCode;
@property (nonatomic, readonly, copy) NSString *characters;
@property (nonatomic, readonly, copy) NSString *charactersIgnoringModifiers;
@property (nonatomic, readonly, getter=isARepeat) signed char ARepeat;
@property (nonatomic, readonly) NSPoint locationInWindow;
@property (nonatomic, readonly) NSInteger buttonNumber;
@property (nonatomic, readonly) NSEventModifierFlags modifierFlags;
@property (nonatomic, readonly) NSGraphicsContext *context;
@property (nonatomic, readonly) double scrollingDeltaX;
@property (nonatomic, readonly) double scrollingDeltaY;
@property (nonatomic, readonly) double deltaX;
@property (nonatomic, readonly) double deltaY;
@property (nonatomic, readonly) double deltaZ;
@property (nonatomic, readonly) float pressure;
@property (nonatomic, readonly, getter=isDirectionInvertedFromDevice) signed char directionInvertedFromDevice;
@property (nonatomic, readonly) signed char hasPreciseScrollingDeltas;
@property (nonatomic, readonly) NSEventPhase phase;
@property (nonatomic, readonly) NSEventPhase momentumPhase;
@property (nonatomic, readonly) long long trackingNumber;
@property (nonatomic, readonly) void *userData;
@property (nonatomic, readonly) double timestamp;
@property (nonatomic, readonly) const void *eventRef;
@property (nonatomic, readonly) short subtype;
@property (nonatomic, readonly) long long data1;
@property (nonatomic, readonly) long long data2;
@property (nonatomic, readonly) double magnification;
@property (nonatomic, readonly) float rotation;
@property (nonatomic, readonly) long long absoluteX;
@property (nonatomic, readonly) long long absoluteY;
@property (nonatomic, readonly) long long absoluteZ;
@property (nonatomic, readonly) unsigned long long buttonMask;
@property (nonatomic, readonly) NSPoint tilt;
@property (nonatomic, readonly) float tangentialPressure;
@property (nonatomic, readonly) unsigned long long vendorID;
@property (nonatomic, readonly) unsigned long long tabletID;
@property (nonatomic, readonly) unsigned long long pointingDeviceID;
@property (nonatomic, readonly) unsigned long long systemTabletID;
@property (nonatomic, readonly) unsigned long long vendorPointingDeviceType;
@property (nonatomic, readonly) unsigned long long pointingDeviceSerialNumber;
@property (nonatomic, readonly) unsigned long long uniqueID;
@property (nonatomic, readonly) unsigned long long capabilityMask;
@property (nonatomic, readonly) unsigned long long pointingDeviceType;
@property (nonatomic, readonly, getter=isEnteringProximity) signed char enteringProximity;
@property (nonatomic, readonly) signed char isGesture;
@property (nonatomic, readonly) struct __CGEvent *CGEvent;
+ (NSEvent *)enterExitEventWithType:(NSEventType)type location:(NSPoint)location
                      modifierFlags:(NSEventModifierFlags)flags timestamp:(double)timestamp
                       windowNumber:(long long)windowNumber context:(NSGraphicsContext *)context
                        eventNumber:(long long)eventNumber trackingNumber:(long long)trackingNumber
                            userData:(void *)userData;
+ (NSEvent *)keyEventWithType:(NSEventType)type location:(NSPoint)location
                modifierFlags:(NSEventModifierFlags)flags timestamp:(double)timestamp
                 windowNumber:(long long)windowNumber context:(NSGraphicsContext *)context
                   characters:(NSString *)characters
    charactersIgnoringModifiers:(NSString *)unmodified isARepeat:(signed char)isARepeat
                      keyCode:(unsigned short)keyCode;
+ (NSEvent *)mouseEventWithType:(NSEventType)type location:(NSPoint)location
                  modifierFlags:(NSEventModifierFlags)flags timestamp:(double)timestamp
                   windowNumber:(long long)windowNumber context:(NSGraphicsContext *)context
                    eventNumber:(long long)eventNumber clickCount:(long long)clickCount
                       pressure:(float)pressure;
+ (NSEvent *)otherEventWithType:(NSEventType)type location:(NSPoint)location
                   modifierFlags:(NSEventModifierFlags)flags timestamp:(double)timestamp
                    windowNumber:(long long)windowNumber context:(NSGraphicsContext *)context
                          subtype:(short)subtype data1:(long long)data1 data2:(long long)data2;
/*
 * CoreGraphics has no native gesture/pressure event kind in the current SDK.
 * Use these factories to supply AppKit gesture data explicitly. For pressure
 * via otherEventWithType:, data1 is an unsigned 16-bit normalized pressure.
 */
+ (NSEvent *)gestureEventWithType:(NSEventType)type location:(NSPoint)location
                    modifierFlags:(NSEventModifierFlags)flags timestamp:(double)timestamp
                     windowNumber:(long long)windowNumber context:(NSGraphicsContext *)context
                          subtype:(short)subtype deltaX:(double)deltaX deltaY:(double)deltaY
                           deltaZ:(double)deltaZ phase:(NSEventPhase)phase;
+ (NSEvent *)eventWithEventRef:(const void *)eventRef;
+ (NSEvent *)eventWithCGEvent:(struct __CGEvent *)event;
- (instancetype)initWithEventRef:(const void *)eventRef;
@end
