// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSString.h>

@class NSStatusItem;
@class NSStatusItemHostListener;
@class NSDiagnosticsHandler;
@class NSPointerArray;

// Public status-bar surface. A bar strongly owns returned items until removal.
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
