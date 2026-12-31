// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSGeometry.h>

@class NSView;
@class NSEvent;
@class NSArray<ObjectType>;
@class NSMutableArray<ObjectType>;
@class NSMutableDictionary<KeyType, ObjectType>;
@class NSMutableSet<ObjectType>;
@class NSNumber;
@class NSString;

typedef NS_ENUM(NSInteger, NSGestureRecognizerState) {
    NSGestureRecognizerStatePossible = 0,
    NSGestureRecognizerStateBegan = 1,
    NSGestureRecognizerStateChanged = 2,
    NSGestureRecognizerStateEnded = 3,
    NSGestureRecognizerStateCancelled = 4,
    NSGestureRecognizerStateFailed = 5
};

@protocol NSGestureRecognizerDelegate <NSObject>
@optional
- (BOOL)gestureRecognizerShouldBegin:(id)recognizer;
- (BOOL)gestureRecognizer:(id)recognizer shouldRecognizeSimultaneouslyWithGestureRecognizer:(id)other;
- (BOOL)gestureRecognizer:(id)recognizer shouldRequireFailureOfGestureRecognizer:(id)other;
- (BOOL)gestureRecognizer:(id)recognizer shouldBeRequiredToFailByGestureRecognizer:(id)other;
@end

// Tahoe 26 x86-64 ivar order. PearOS-only data is stored with associations.
@interface NSGestureRecognizer : NSObject {
@private
    id _node;
    signed char _shouldBeArchived;
    NSMutableArray *_targets;
    id _target;
    SEL _action;
    NSMutableArray *_delayedEvents;
    id _container;
    id _delegate;
    NSMutableSet *_friends;
    long long _state_DO_NOT_USE_DIRECTLY;
    struct {
        unsigned int delegateShouldBegin:1, delegateCanPrevent:1, delegateCanBePrevented:1;
        unsigned int delegateShouldRecognizeSimultaneously:1, delegateShouldAttemptToRecognizeWithEvent:1;
        unsigned int delegateShouldRequireFailure:1, delegateShouldBeRequiredToFail:1, delegateFailed:1;
        unsigned int privateDelegateShouldBegin:1, privateDelegateCanPrevent:1, privateDelegateCanBePrevented:1;
        unsigned int privateDelegateShouldRecognizeSimultaneously:1, privateDelegateShouldAttemptToRecognizeWithEvent:1;
        unsigned int privateDelegateShouldRequireFailure:1, privateDelegateShouldBeRequiredToFail:1;
        unsigned int privateDelegateCanCancel:1, privateDelegateCanBeCancelled:1;
        unsigned int privateDelegateAcceptsBeingFailureRequirement:1, privateDelegateAcceptsBeingFailureDependent:1;
        unsigned int subclassShouldRequireFailure:1, subclassShouldBeRequiredToFail:1;
        unsigned int privateSubclassShouldRequireFailure:1, privateSubclassShouldBeRequiredToFail:1;
        unsigned int hasSubclassDynamicFailureRequirements:1, hasDelegateDynamicFailureRequirements:1;
        unsigned int queriedFailureRequirements:1, disabled_DO_NOT_USE_DIRECTLY:1, dirty:1, delivered:1;
        unsigned int deliveredEndedOrCancelled:1, continuous:1, requiresDelayedBegan:1;
        unsigned int willBeginAfterSatisfyingFailureRequirements:1, requiresSystemGesturesToFail:1;
        unsigned int acceptsFailureRequirements:1, cancelsTouchesInView:1, skipUpdatingContainerInSetView:1;
        unsigned int insideSetState:1;
    } _gestureFlags;
    unsigned long long _delayFlags;
    NSMutableSet *_failureRequirements;
    NSMutableSet *_failureDependents;
    id _failureMap;
    id _activePressureConfiguration;
    id _touchDevice;
    id _gestureEnvironment;
    long long _touchContextId;
    unsigned long long _allowedTouchTypes;
    id _componentController;
    struct {
        unsigned int sendsActionWhenPossible:1;
        unsigned int privateDelegateShouldSendActionWhenPossibleConcurrentlyWithRecognizer:1;
        unsigned int delegateShouldSendActionWhenPossibleConcurrentlyWithRecognizer:1;
        unsigned int delegateIsUnsafeUnretained:1, targetIsUnsafeUnretained:1;
        unsigned int privateDelegateShouldReceiveTouch:1, delegateShouldReceiveTouch:1, reserved:24;
    } _additionalFlags;
}
- (instancetype)initWithTarget:(id)target action:(SEL)action;
- (void)addTarget:(id)target action:(SEL)action;
- (void)removeTarget:(id)target action:(SEL)action;
@property (nonatomic, weak) id target;
@property (nonatomic) SEL action;
@property (nonatomic, readonly) NSGestureRecognizerState state;
@property (nonatomic, weak) id<NSGestureRecognizerDelegate> delegate;
@property (nonatomic, getter=isEnabled) BOOL enabled;
@property (nonatomic, readonly, weak) NSView *view;
@property (nonatomic) BOOL cancelsTouchesInView;
@property (nonatomic) BOOL delaysPrimaryMouseButtonEvents;
@property (nonatomic) BOOL delaysSecondaryMouseButtonEvents;
@property (nonatomic) BOOL delaysOtherMouseButtonEvents;
@property (nonatomic) BOOL delaysKeyEvents;
@property (nonatomic) BOOL delaysMagnificationEvents;
@property (nonatomic) BOOL delaysRotationEvents;
@property (nonatomic, copy) NSString *name;
@property (nonatomic, readonly) unsigned long long modifierFlags;
- (void)reset;
- (void)setView:(NSView *)view;
- (NSPoint)locationInView:(NSView *)view;
- (void)mouseDown:(NSEvent *)event;
- (void)mouseDragged:(NSEvent *)event;
- (void)mouseUp:(NSEvent *)event;
- (void)rightMouseDown:(NSEvent *)event;
- (void)rightMouseDragged:(NSEvent *)event;
- (void)rightMouseUp:(NSEvent *)event;
- (void)otherMouseDown:(NSEvent *)event;
- (void)otherMouseDragged:(NSEvent *)event;
- (void)otherMouseUp:(NSEvent *)event;
- (void)scrollWheel:(NSEvent *)event;
- (void)magnifyWithEvent:(NSEvent *)event;
- (void)rotateWithEvent:(NSEvent *)event;
- (void)swipeWithEvent:(NSEvent *)event;
- (void)pressureChangeWithEvent:(NSEvent *)event;
- (void)touchesBeganWithEvent:(NSEvent *)event;
- (void)touchesMovedWithEvent:(NSEvent *)event;
- (void)touchesEndedWithEvent:(NSEvent *)event;
- (void)touchesCancelledWithEvent:(NSEvent *)event;
- (BOOL)canPreventGestureRecognizer:(NSGestureRecognizer *)other;
- (BOOL)canBePreventedByGestureRecognizer:(NSGestureRecognizer *)other;
- (void)requireOtherGestureToFail:(NSGestureRecognizer *)other;
- (void)removeFailureRequirement:(NSGestureRecognizer *)other;
- (BOOL)shouldRequireFailureOfGestureRecognizer:(NSGestureRecognizer *)other;
- (BOOL)shouldBeRequiredToFailByGestureRecognizer:(NSGestureRecognizer *)other;
@end

@interface NSClickGestureRecognizer : NSGestureRecognizer
{
@private
    long long _flags;
    NSPoint _location;
    unsigned long long _buttonMask;
    long long _numberOfClicksRequired;
    long long _currentButtonCount;
    long long _activeButtonCount;
    long long _currentClickCount;
    double _allowableMovement;
    long long _behavior;
    long long _stage;
    double _pressure;
    double _stageTransition;
    long long _numberOfTouchesRequired;
    long long _activeTouchCount;
    NSMutableArray *_trackingTouchIdentities;
}
@property double allowableMovement;
@property long long behavior;
@property unsigned long long buttonMask;
@property long long numberOfClicksRequired;
@property long long numberOfTouchesRequired;
@property (readonly) long long stage;
@property (readonly) double pressure;
@property (readonly) double stageTransition;
@end
@interface NSPanGestureRecognizer : NSGestureRecognizer
{
@private
    NSPoint _location;
    NSPoint _translation;
    unsigned long long _buttonMask;
    long long _buttonCount;
    id _velocityFilter;
    double _timestamp;
    unsigned long long _modifierFlags;
    NSPoint _locationInWindow;
    long long _numberOfTouchesRequired;
    long long _activeTouchCount;
    NSMutableArray *_trackingTouchIdentities;
    NSArray *_currentTouches;
    signed char _translatesContextOrigin;
}
@property unsigned long long buttonMask;
@property long long numberOfTouchesRequired;
- (NSPoint)translationInView:(NSView *)view;
- (void)setTranslation:(NSPoint)translation inView:(NSView *)view;
- (NSPoint)velocityInView:(NSView *)view;
@end
@interface NSPressGestureRecognizer : NSGestureRecognizer
{
@private
    NSPoint _location;
    unsigned long long _buttonMask;
    double _minimumPressDuration;
    double _allowableMovement;
    long long _buttonCount;
    struct {
        unsigned int enoughTimeElapsed:1, gotButtonUp:1, hasCustomMinPressDuration:1;
        unsigned int hasCustomAllowableMovement:1, cancelPastAllowableMovement:1, reserved:27;
    } _lcflags;
    long long _numberOfTouchesRequired;
    long long _activeTouchCount;
    NSMutableArray *_trackingTouchIdentities;
    NSArray *_currentTouches;
}
@property BOOL cancelPastAllowableMovement;
@property unsigned long long buttonMask;
@property double minimumPressDuration;
@property double allowableMovement;
@property long long numberOfTouchesRequired;
@property (readonly, retain) NSArray *touches;
@end
@interface NSMagnificationGestureRecognizer : NSGestureRecognizer
{
@private
    NSPoint _location;
    NSPoint _translation;
    double _magnification;
    id _touchID1;
    id _touchID2;
    double _initialTouchDistance;
    id _transformAnalyzer;
    NSArray *_currentTouches;
}
@property double magnification;
- (NSPoint)translationInView:(NSView *)view;
- (void)setTranslation:(NSPoint)translation inView:(NSView *)view;
@end
@interface NSRotationGestureRecognizer : NSGestureRecognizer
{
@private
    NSPoint _location;
    NSPoint _reserved1;
    double _rotation;
    id _touchID1;
    id _touchID2;
    double _initialTouchAngle;
    double _currentTouchAngle;
    double _initialTouchDistance;
    long long _currentRotationCount;
    double _lastTouchTime;
    double _velocity;
    double _previousVelocity;
    NSPoint _anchorSceneReferencePoint;
    id _transformAnalyzer;
    NSArray *_currentTouches;
}
@property double rotation;
@property double rotationInDegrees;
@end
@interface NSSwipeGestureRecognizer : NSGestureRecognizer
{
@private
    double _maximumDuration;
    double _minimumPrimaryMovement;
    double _maximumPrimaryMovement;
    double _minimumSecondaryMovement;
    double _maximumSecondaryMovement;
    double _rateOfMinimumMovementDecay;
    double _rateOfMaximumMovementDecay;
    double _allowedPrimaryMovementSlop;
    unsigned long long _buttonMask;
    unsigned long long _buttonCount;
    unsigned long long _numberOfTouchesRequired;
    NSMutableArray *_touches;
    unsigned long long _activeTouchOrButtonCount;
    unsigned long long _direction;
    NSPoint _startLocation;
    NSMutableDictionary *_startLocations;
    double _startTime;
    id _invalidationTimer;
    long long _flags;
}
@property double maximumDuration;
@property double minimumPrimaryMovement;
@property double maximumPrimaryMovement;
@property double minimumSecondaryMovement;
@property double maximumSecondaryMovement;
@property double rateOfMinimumMovementDecay;
@property double rateOfMaximumMovementDecay;
@property double allowedPrimaryMovementSlop;
@property unsigned long long buttonMask;
@property unsigned long long direction;
@property unsigned long long numberOfTouchesRequired;
@property (readonly) NSPoint startPoint;
@end
@interface NSLongClickGestureRecognizer : NSGestureRecognizer
@property unsigned long long buttonMask;
@property double minimumPressDuration;
@property double allowableMovement;
@end
@interface NSImmediateActionGestureRecognizer : NSGestureRecognizer
{
@private
    long long _flags;
    NSPoint _location;
    NSPoint _startLocation;
    long long _style;
    NSEvent *_startEvent;
    id _forceClickMonitor;
    id _animationController;
}
@property long long style;
@end
@interface NSAcceleratorGestureRecognizer : NSGestureRecognizer
{
@private
    NSPoint _location;
    long long _stage;
    double _pressure;
}
@property (readonly) long long stage;
@property (readonly) double pressure;
@end
@interface NSPressureSensitivePanGestureRecognizer : NSPanGestureRecognizer
{
@private
    double _defaultPressure;
    double _pressure;
    long long _flags;
}
@property double defaultPressure;
@property BOOL recognizesOnPressureChange;
@property (readonly) double pressure;
@end
@interface NSPulseGestureRecognizer : NSGestureRecognizer
{
@private
    NSPoint _location;
    double _pressure;
    long long _stage;
    double _stageTransition;
    long long _flags;
}
@property BOOL recognizesOnMouseDown;
@property (readonly) double pressure;
@property (readonly) long long stage;
@property (readonly) double stageTransition;
@end
