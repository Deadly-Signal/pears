// SPDX-License-Identifier: MIT
#import <AppKit/NSLevelIndicator.h>
#import <AppKit/NSCell.h>
#import <AppKit/NSImage.h>
#import <objc/message.h>

#include <assert.h>
#include <float.h>
#include <math.h>

@interface NSLevelIndicatorCellForGeometryTest : NSCell
@property NSRect returnedTickRect;
@property long long receivedIndex;
@end

@implementation NSLevelIndicatorCellForGeometryTest
- (NSRect)rectOfTickMarkAtIndex:(long long)index
{
    self.receivedIndex = index;
    return self.returnedTickRect;
}
@end

@interface NSLevelIndicatorCellForValueTest : NSCell
@property double returnedValue;
@property long long receivedIndex;
@end

@implementation NSLevelIndicatorCellForValueTest
- (double)tickMarkValueAtIndex:(long long)index
{
    self.receivedIndex = index;
    return self.returnedValue;
}
@end

@interface NSLevelIndicatorCellForTieredTest : NSCell
@property signed char drawsTieredCapacityLevels;
@property unsigned long long levelIndicatorStyle;
@property double minValue;
@property double maxValue;
@property double warningValue;
@property double criticalValue;
@property unsigned long long tickMarkPosition;
@property long long numberOfTickMarks;
@property long long numberOfMajorTickMarks;
@property signed char selectable;
@property long long placeholderVisibility;
@property double doubleValue;
@property (retain) NSImage *ratingImage;
@property (retain) NSImage *ratingPlaceholderImage;
@end

@implementation NSLevelIndicatorCellForTieredTest
@end

@interface NSLevelIndicatorProviderProbe : NSObject
@property BOOL wasDrawn;
- (void)drawWithFrame:(NSRect)frame inView:(id)view;
@end

@implementation NSLevelIndicatorProviderProbe
- (void)drawWithFrame:(NSRect)frame inView:(id)view
{
    (void)frame;
    (void)view;
    self.wasDrawn = YES;
}
@end

@interface NSLevelIndicatorProviderHost : NSLevelIndicator
@property (retain) NSLevelIndicatorProviderProbe *probe;
- (id)_visualProvider;
- (id)_ratingVisualProvider;
@end

@implementation NSLevelIndicatorProviderHost
- (id)_visualProvider { return self.probe; }
- (id)_ratingVisualProvider { return self.probe; }
@end

int main(void)
{
    NSLevelIndicatorProviderHost *providerHost =
        [[NSLevelIndicatorProviderHost alloc]
            initWithFrame:NSMakeRect(0, 0, 30, 8)];
    ((void (*)(id, SEL, id))objc_msgSend)(
        providerHost, sel_registerName("setCell:"), nil);
    providerHost.probe = [[NSLevelIndicatorProviderProbe alloc] init];
    providerHost.levelIndicatorStyle = NSRatingLevelIndicatorStyle;
    [providerHost drawRect:NSMakeRect(0, 0, 30, 8)];
    assert(providerHost.probe.wasDrawn);

    NSLevelIndicator *indicator =
        [[NSLevelIndicator alloc] initWithFrame:NSMakeRect(0, 0, 100, 12)];
    assert(indicator.minValue == 0.0);
    assert(indicator.maxValue == 1.0);
    assert(NSEqualRects([indicator rectOfTickMarkAtIndex:0], NSZeroRect));
    NSLevelIndicatorCellForGeometryTest *geometryCell =
        [[NSLevelIndicatorCellForGeometryTest alloc] init];
    geometryCell.returnedTickRect = NSMakeRect(7, 3, 2, 5);
    ((void (*)(id, SEL, id))objc_msgSend)(
        indicator, sel_registerName("setCell:"), geometryCell);
    assert(NSEqualRects([indicator rectOfTickMarkAtIndex:3],
                        NSMakeRect(7, 3, 2, 5)));
    assert(geometryCell.receivedIndex == 3);
    NSLevelIndicatorCellForValueTest *valueCell =
        [[NSLevelIndicatorCellForValueTest alloc] init];
    valueCell.returnedValue = 42.5;
    ((void (*)(id, SEL, id))objc_msgSend)(
        indicator, sel_registerName("setCell:"), valueCell);
    assert([indicator tickMarkValueAtIndex:77] == 42.5);
    assert(valueCell.receivedIndex == 77);
    NSLevelIndicatorCellForTieredTest *tieredCell =
        [[NSLevelIndicatorCellForTieredTest alloc] init];
    ((void (*)(id, SEL, id))objc_msgSend)(
        indicator, sel_registerName("setCell:"), tieredCell);
    assert(!indicator.drawsTieredCapacityLevels);
    indicator.drawsTieredCapacityLevels = 1;
    assert(indicator.drawsTieredCapacityLevels);
    assert(tieredCell.drawsTieredCapacityLevels);
    indicator.drawsTieredCapacityLevels = -1;
    assert(indicator.drawsTieredCapacityLevels);
    indicator.drawsTieredCapacityLevels = 0;
    assert(!indicator.drawsTieredCapacityLevels);
    indicator.minValue = -2.0;
    indicator.maxValue = 8.0;
    indicator.warningValue = 6.0;
    indicator.criticalValue = 7.0;
    indicator.doubleValue = 6.5;
    indicator.levelIndicatorStyle = NSDiscreteCapacityLevelIndicatorStyle;
    indicator.tickMarkPosition = NSTickMarkPositionAbove;
    indicator.numberOfTickMarks = 5;
    indicator.numberOfMajorTickMarks = 3;
    indicator.editable = 1;
    indicator.placeholderVisibility = NSLevelIndicatorPlaceholderVisibilityAlways;
    [indicator updateCell:tieredCell];
    assert(tieredCell.minValue == -2.0);
    assert(tieredCell.maxValue == 8.0);
    assert(tieredCell.warningValue == 6.0);
    assert(tieredCell.criticalValue == 7.0);
    assert(tieredCell.doubleValue == 6.5);
    assert(tieredCell.levelIndicatorStyle == NSDiscreteCapacityLevelIndicatorStyle);
    assert(tieredCell.tickMarkPosition == NSTickMarkPositionAbove);
    assert(tieredCell.numberOfTickMarks == 5);
    assert(tieredCell.numberOfMajorTickMarks == 3);
    assert(tieredCell.selectable);
    assert(tieredCell.placeholderVisibility ==
           NSLevelIndicatorPlaceholderVisibilityAlways);
    NSImage *ratingImage = [[NSImage alloc] initWithSize:NSMakeSize(8, 8)];
    NSImage *placeholderImage = [[NSImage alloc] initWithSize:NSMakeSize(9, 9)];
    indicator.ratingImage = ratingImage;
    indicator.ratingPlaceholderImage = placeholderImage;
    assert(indicator.ratingImage == ratingImage);
    assert(indicator.ratingPlaceholderImage == placeholderImage);
    assert(tieredCell.ratingImage == ratingImage);
    assert(tieredCell.ratingPlaceholderImage == placeholderImage);
    NSLevelIndicatorCellForTieredTest *replacementCell =
        [[NSLevelIndicatorCellForTieredTest alloc] init];
    ((void (*)(id, SEL, id))objc_msgSend)(
        indicator, sel_registerName("setCell:"), replacementCell);
    assert(replacementCell.ratingImage == ratingImage);
    assert(replacementCell.ratingPlaceholderImage == placeholderImage);
    indicator.ratingImage = nil;
    indicator.ratingPlaceholderImage = nil;
    assert(replacementCell.ratingImage == nil);
    assert(replacementCell.ratingPlaceholderImage == nil);
    indicator.warningValue = 5.5;
    assert(tieredCell.warningValue == 5.5);

    indicator.warningValue = 5.0;
    indicator.criticalValue = 7.0;
    assert(indicator.warningValue == 5.0);
    assert(indicator.criticalValue == 7.0);
    indicator.warningValue = 12.0;
    indicator.criticalValue = -4.0;
    assert(indicator.warningValue == 12.0);
    assert(indicator.criticalValue == -4.0);
    indicator.doubleValue = 9.0;
    assert(indicator.doubleValue == 9.0);
    indicator.doubleValue = -3.0;
    assert(indicator.doubleValue == -3.0);
    indicator.minValue = 10.0;
    assert(indicator.minValue == 10.0);
    assert(indicator.maxValue == 8.0);
    assert(indicator.doubleValue == -3.0);
    indicator.maxValue = -10.0;
    assert(indicator.maxValue == -10.0);
    indicator.minValue = -2.0;
    indicator.maxValue = 8.0;
    indicator.levelIndicatorStyle = NSDiscreteCapacityLevelIndicatorStyle;
    indicator.levelIndicatorStyle = (NSLevelIndicatorStyle)99;
    assert(indicator.levelIndicatorStyle == NSDiscreteCapacityLevelIndicatorStyle);
    indicator.levelIndicatorStyle = NSRatingLevelIndicatorStyle;
    assert(indicator.levelIndicatorStyle == NSRatingLevelIndicatorStyle);
    indicator.levelIndicatorStyle = NSDiscreteCapacityLevelIndicatorStyle;
    indicator.editable = 1;
    assert(indicator.levelIndicatorStyle == NSDiscreteCapacityLevelIndicatorStyle);
    assert(indicator.isEditable);
    indicator.numberOfTickMarks = 5;
    indicator.numberOfMajorTickMarks = 9;
    assert(indicator.numberOfTickMarks == 5);
    assert(indicator.numberOfMajorTickMarks == 5);
    assert([indicator tickMarkValueAtIndex:0] == -2.0);
    assert([indicator tickMarkValueAtIndex:2] == 3.0);
    assert([indicator tickMarkValueAtIndex:4] == 8.0);
    assert(isnan([indicator tickMarkValueAtIndex:-1]));
    assert(isnan([indicator tickMarkValueAtIndex:5]));
    indicator.numberOfTickMarks = 1;
    assert([indicator tickMarkValueAtIndex:0] == 3.0);
    indicator.minValue = DBL_MAX * 0.75;
    indicator.maxValue = DBL_MAX;
    indicator.numberOfTickMarks = 3;
    assert([indicator tickMarkValueAtIndex:0] == DBL_MAX * 0.75);
    assert(isfinite([indicator tickMarkValueAtIndex:1]));
    indicator.numberOfTickMarks = -3;
    assert(indicator.numberOfTickMarks == 0);
    assert(indicator.numberOfMajorTickMarks == 0);
    indicator.tickMarkPosition = NSTickMarkPositionAbove;
    assert(indicator.tickMarkPosition == NSTickMarkPositionAbove);
    indicator.tickMarkPosition = (NSTickMarkPosition)2;
    assert(indicator.tickMarkPosition == NSTickMarkPositionAbove);
    assert(indicator.placeholderVisibility ==
           NSLevelIndicatorPlaceholderVisibilityAutomatic);
    indicator.placeholderVisibility = NSLevelIndicatorPlaceholderVisibilityAlways;
    assert(indicator.placeholderVisibility ==
           NSLevelIndicatorPlaceholderVisibilityAlways);
    indicator.placeholderVisibility =
        NSLevelIndicatorPlaceholderVisibilityWhileEditing;
    assert(indicator.placeholderVisibility ==
           NSLevelIndicatorPlaceholderVisibilityWhileEditing);
    indicator.placeholderVisibility = NSLevelIndicatorPlaceholderVisibilityNever;
    assert(indicator.placeholderVisibility ==
           NSLevelIndicatorPlaceholderVisibilityNever);
    indicator.placeholderVisibility = (NSLevelIndicatorPlaceholderVisibility)4;
    assert(indicator.placeholderVisibility ==
           NSLevelIndicatorPlaceholderVisibilityNever);
    indicator.minValue = -DBL_MAX;
    indicator.maxValue = DBL_MAX;
    indicator.numberOfTickMarks = 3;
    ((void (*)(id, SEL, id))objc_msgSend)(
        indicator, sel_registerName("setCell:"), nil);
    assert([indicator tickMarkValueAtIndex:0] == -DBL_MAX);
    assert([indicator tickMarkValueAtIndex:1] == 0.0);
    assert([indicator tickMarkValueAtIndex:2] == DBL_MAX);
    indicator.numberOfTickMarks = 1;
    assert([indicator tickMarkValueAtIndex:0] == 0.0);
    return 0;
}
