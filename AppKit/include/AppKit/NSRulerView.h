// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSClipView.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSString.h>

@class NSRulerMarker;
@class NSScrollView;
@class NSMutableArray;
@class NSEvent;

// Tahoe 26 x86-64 declaration: ivar order follows the ipsw class-dump
// generated from the cached 25G229 AppKit header.
@interface NSRulerView : NSView {
@private
    __weak NSScrollView *_scrollView;
    unsigned long long _orientation;
    NSString *_units;
    double _originOffset;
    double _ruleThickness;
    double _thicknessForMarkers;
    double _thicknessForAccessoryView;
    __weak NSView *_clientView;
    NSMutableArray *_markers;
    NSView *_accessoryView;
    NSDictionary *_cachedHashDict;
    double _cachedDocViewToRulerConversion;
    NSRulerMarker *_draggingMarker;
    id _accessibilityPanelController;
    NSMutableArray *_markerLines;
    id _draggingMarkerView;
    id _formattedHashLabelCache;
    NSView *_contentView;
    struct {
        unsigned int _showTooltip : 1;
        unsigned int _rtlLayoutDirection : 1;
        unsigned int _accessoryHostMode : 1;
        unsigned int _reserved : 29;
    } _rvFlags;
}

+ (void)registerUnitWithName:(NSString *)name
                abbreviation:(NSString *)abbreviation
  unitToPointsConversionFactor:(double)factor
                  stepUpCycle:(NSArray *)stepUpCycle
                stepDownCycle:(NSArray *)stepDownCycle;

- (instancetype)initWithScrollView:(NSScrollView *)scrollView
                       orientation:(unsigned long long)orientation;

@property (nonatomic, weak) NSScrollView *scrollView;
@property unsigned long long orientation;
@property (readonly) double baselineLocation;
@property (readonly) double requiredThickness;
@property double ruleThickness;
@property double reservedThicknessForMarkers;
@property double reservedThicknessForAccessoryView;
@property (copy) NSString *measurementUnits;
@property double originOffset;
@property (nonatomic, weak) NSView *clientView;
@property (copy) NSArray *markers;
@property (retain) NSView *accessoryView;
@property (readonly, getter=isFlipped) signed char flipped;
- (void)addMarker:(NSRulerMarker *)marker;
- (void)removeMarker:(NSRulerMarker *)marker;
- (double)_locationFromUnitsValue:(double)value;
- (double)_unitsForRulerLocation:(double)location;
- (void)drawHashMarksAndLabelsInRect:(NSRect)rect;
- (void)drawMarkersInRect:(NSRect)rect;
- (signed char)trackMarker:(NSRulerMarker *)marker withMouseEvent:(NSEvent *)event;
- (void)_addMarker:(NSRulerMarker *)marker;
- (void)_cancelAddMarker:(NSRulerMarker *)marker;
@end
