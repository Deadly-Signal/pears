// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSActionCell.h>
#import <AppKit/NSImage.h>

@class NSArray, NSMutableArray, NSMenu;

@interface NSSegmentedCell : NSActionCell {
@package
    NSMutableArray *_segmentItems;
    long long _selectedSegment;
    long long _keySegment;
    NSRect _lastBounds;
    struct {
        unsigned int trackingMode : 3;
        unsigned int trimmedLabels : 1;
        unsigned int drawing : 1;
        unsigned int recalcToolTips : 1;
        unsigned int usesWindowsStyle : 1;
        unsigned int dontShowSelectedAndPressedAppearance : 1;
        unsigned int menuShouldBeUniquedAgainstMain : 1;
        unsigned int style : 8;
        unsigned int segmentedSeparated : 1;
        unsigned int observingAllowsRollover : 1;
        unsigned int visualProviderNeedsRefresh : 1;
        unsigned int reserved : 10;
    } _seFlags;
    NSMutableArray *_segmentTrackingInfo;
    id _menuUniquer;
    long long _toolbarAppearance;
    id _visualProvider;
    id _bezelConfiguration;
}
- (instancetype)init;
- (NSInteger)segmentCount;
- (void)setSegmentCount:(NSInteger)count;
- (NSInteger)selectedSegment;
- (void)setSelectedSegment:(NSInteger)segment;
- (NSInteger)segmentStyle;
- (void)setSegmentStyle:(NSInteger)style;
- (unsigned long long)trackingMode;
- (void)setTrackingMode:(unsigned long long)mode;
- (NSString *)labelForSegment:(NSInteger)segment;
- (void)setLabel:(NSString *)label forSegment:(NSInteger)segment;
- (NSImage *)imageForSegment:(NSInteger)segment;
- (void)setImage:(NSImage *)image forSegment:(NSInteger)segment;
- (signed char)isSelectedForSegment:(NSInteger)segment;
- (void)setSelected:(signed char)selected forSegment:(NSInteger)segment;
- (signed char)isEnabledForSegment:(NSInteger)segment;
- (void)setEnabled:(signed char)enabled forSegment:(NSInteger)segment;
- (void)setWidth:(double)width forSegment:(NSInteger)segment;
- (double)widthForSegment:(NSInteger)segment;
- (NSInteger)tagForSegment:(NSInteger)segment;
- (void)setTag:(NSInteger)tag forSegment:(NSInteger)segment;
- (NSMenu *)menuForSegment:(NSInteger)segment;
- (void)setMenu:(NSMenu *)menu forSegment:(NSInteger)segment;
- (NSRect)rectForSegment:(NSInteger)segment inFrame:(NSRect)frame;
- (NSInteger)indexOfSegmentContainingPoint:(NSPoint)point inCellFrame:(NSRect)frame;
- (void)drawWithFrame:(NSRect)frame inView:(id)view;
- (void)drawSegment:(NSInteger)segment inFrame:(NSRect)frame withView:(id)view;
@end
