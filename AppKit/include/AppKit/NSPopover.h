// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSResponder.h>
#import <Foundation/NSGeometry.h>
#import <Foundation/NSNotification.h>

@class NSView;
@class NSWindow;
@class NSViewController;
@class NSAppearance;
@class NSPopover;

@protocol NSPopoverDelegate <NSObject>
@optional
- (BOOL)popoverShouldDetach:(NSPopover *)popover;
- (void)popoverDidDetach:(NSPopover *)popover;
- (NSWindow *)detachableWindowForPopover:(NSPopover *)popover;
- (void)popoverWillShow:(NSPopover *)popover;
- (void)popoverDidShow:(NSPopover *)popover;
- (BOOL)popoverShouldClose:(NSPopover *)popover;
- (void)popoverWillClose:(NSPopover *)popover;
- (void)popoverDidClose:(NSPopover *)popover;
@end

typedef unsigned long NSPopoverBehavior;
typedef unsigned long NSPopoverAnchorEdge;
FOUNDATION_EXPORT NSNotificationName const NSPopoverWillShowNotification;
FOUNDATION_EXPORT NSNotificationName const NSPopoverDidShowNotification;
FOUNDATION_EXPORT NSNotificationName const NSPopoverWillCloseNotification;
FOUNDATION_EXPORT NSNotificationName const NSPopoverDidCloseNotification;
enum {
    NSPopoverBehaviorApplicationDefined = 0,
    NSPopoverBehaviorTransient = 1,
    NSPopoverBehaviorSemitransient = 2
};

// Tahoe 26 x86-64 layout: ivars retain the observed offsets through 0xb1.
@interface NSPopover : NSResponder {
@private
    id _bindingAdaptor;                         // 0x20
    __weak id _delegate;                        // 0x28
    id _visualRepresentation;                   // 0x30
    __weak NSView *_positioningView;             // 0x38
    NSViewController *_contentViewController;   // 0x40
    __weak NSWindow *_positioningWindow;         // 0x48
    NSAppearance *_appearance;                  // 0x50
    long long _behavior;                        // 0x58
    id _popoverPrivateData;                     // 0x60
    unsigned long long _preferredEdge;          // 0x68
    NSSize _contentSize;                        // 0x70
    NSRect _positioningRect;                    // 0x80
    id _postCloseBlock;                         // 0xa0
    signed char _isInDetachingDrag;             // 0xa8
    unsigned int _flags;                        // 0xac
    signed char _hasFullSizeContent;             // 0xb0
}
+ (NSSize)defaultContentSize;
- (instancetype)init;
@property (nonatomic, weak) id<NSPopoverDelegate> delegate;
@property (nonatomic, retain) NSView *positioningView;
@property (nonatomic, retain) NSWindow *positioningWindow;
@property (nonatomic, retain) NSViewController *contentViewController;
@property (nonatomic) NSPopoverBehavior behavior;
@property (nonatomic, retain) NSAppearance *appearance;
@property (nonatomic, readonly) NSAppearance *effectiveAppearance;
@property (nonatomic) BOOL animates;
@property (nonatomic) NSSize contentSize;
@property (nonatomic) NSRect positioningRect;
@property (nonatomic) NSPopoverAnchorEdge anchorEdge;
@property (nonatomic) BOOL hasFullSizeContent;
@property (nonatomic, readonly, getter=isShown) BOOL shown;
@property (nonatomic, readonly, getter=isDetached) BOOL detached;
- (NSWindow *)_popoverWindow;
- (void)showRelativeToRect:(NSRect)rect
                    ofView:(NSView *)view
             preferredEdge:(NSPopoverAnchorEdge)edge;
- (void)showRelativeToToolbarItem:(id)item;
- (void)detach;
- (void)close;
@end
