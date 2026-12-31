// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSResponder.h>
#import <Foundation/NSGeometry.h>
#import <Foundation/NSObject.h>

@class NSView;
@class NSWindow;
@class NSString;

typedef unsigned long NSDrawerState;
typedef unsigned long NSDrawerEdge;
enum {
    NSDrawerClosedState = 0,
    NSDrawerOpeningState = 1,
    NSDrawerOpenState = 2,
    NSDrawerClosingState = 3
};
enum {
    NSDrawerMinX = 1,
    NSDrawerMinY = 2,
    NSDrawerMaxX = 3,
    NSDrawerMaxY = 4
};

@protocol NSDrawerDelegate <NSObject>
@optional
- (BOOL)drawerShouldOpen:(id)drawer;
- (BOOL)drawerShouldClose:(id)drawer;
- (void)drawerWillOpen:(id)drawer;
- (void)drawerDidOpen:(id)drawer;
- (void)drawerWillClose:(id)drawer;
- (void)drawerDidClose:(id)drawer;
@end

// Tahoe 26 x86-64 layout: keep every ivar in reference order and at its
// measured offset. Additional content and size state is held in associations.
@interface NSDrawer : NSResponder {
@private
    unsigned long long _drawerState;             // 0x20
    unsigned long long _drawerNextState;         // 0x28
    unsigned long long _drawerEdge;              // 0x30
    unsigned long long _drawerNextEdge;          // 0x38
    unsigned long long _drawerPreferredEdge;     // 0x40
    float _drawerPercent;                        // 0x48
    float _drawerPercentSaved;                   // 0x4c
    double _drawerLeadingOffset;                 // 0x50
    double _drawerTrailingOffset;                // 0x58
    id _drawerLock;                              // 0x60
    __weak NSWindow *_drawerParentWindow;        // 0x68
    NSWindow *_drawerNextParentWindow;           // 0x70
    id _drawerSaveName;                          // 0x78
    double _drawerStartTime;                     // 0x80
    double _drawerTotalTime;                     // 0x88
    void *_drawerLoop;                           // 0x90
    void *_drawerTimer;                          // 0x98
    __weak id _drawerDelegate;                   // 0xa0
    unsigned int _drawerFlags;                   // 0xa8
    void *_drawerObserver;                       // 0xb0
    NSWindow *_drawerWindow;                     // 0xb8
}
- (instancetype)initWithContentSize:(NSSize)size preferredEdge:(NSDrawerEdge)edge;
@property (nonatomic, weak) NSWindow *parentWindow;
@property (nonatomic, retain) NSView *contentView;
@property (nonatomic) NSDrawerEdge preferredEdge;
@property (nonatomic, weak) id<NSDrawerDelegate> delegate;
@property (nonatomic, copy) NSString *name;
@property (nonatomic, readonly) NSDrawerState state;
@property (nonatomic, readonly) NSDrawerEdge edge;
@property (nonatomic) NSSize contentSize;
// Content dimensions are kept within the configured minimum and maximum.
@property (nonatomic) NSSize minContentSize;
@property (nonatomic) NSSize maxContentSize;
@property (nonatomic) double leadingOffset;
@property (nonatomic) double trailingOffset;
- (BOOL)isOpen;
- (void)open;
- (void)openOnEdge:(NSDrawerEdge)edge;
- (void)close;
- (void)toggle:(id)sender;
@end
