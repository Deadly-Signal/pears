// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSString.h>

@class NSStatusItem;
@class NSStatusItemHostListener;
@class NSDiagnosticsHandler;
@class NSPointerArray;

// Public system status-bar surface. The current renderer is a single-screen,
// app-owned window whose buttons use the normal NSWindow event path. A bar
// strongly owns items returned by statusItemWithLength: until removal.
@interface NSStatusBar : NSObject {
@private
    NSPointerArray *_items;
    long long _registeredForNote;
    NSStatusItemHostListener *_localItemListener;
    NSMutableArray *_localItemHosts;
    NSString *_localWorkspaceServiceIdentifier;
    long long _testingConfig;
    NSDiagnosticsHandler *_diagnosticsHandler;
}
+ (instancetype)systemStatusBar;
- (NSStatusItem *)statusItemWithLength:(double)length;
- (void)removeStatusItem:(NSStatusItem *)item;
- (NSUInteger)numberOfStatusItems;
- (NSStatusItem *)statusItemAtIndex:(NSUInteger)index;
- (NSInteger)indexOfStatusItem:(NSStatusItem *)item;
@property (nonatomic, readonly, getter=isVertical) BOOL vertical;
@property (nonatomic, readonly) double thickness;
@end
