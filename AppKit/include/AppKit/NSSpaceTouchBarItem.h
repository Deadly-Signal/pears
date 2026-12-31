// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSTouchBar.h>
@protocol NSTouchBarItemTypeSpace @end
@interface NSSpaceTouchBarItem : NSTouchBarItem <NSTouchBarItemTypeSpace> {
@private
    double _minimumWidth;
    double _maximumWidth;
}
+ (instancetype)largeFixedSpace;
+ (instancetype)smallFixedSpace;
+ (instancetype)flexibleSpace;
+ (double)standardLargeSpace;
+ (double)standardSmallSpace;
- (instancetype)initWithIdentifier:(NSString *)identifier minimumWidth:(double)minimumWidth maximumWidth:(double)maximumWidth;
@property (readonly) double minimumWidth;
@property (readonly) double maximumWidth;
@property BOOL appearsInCustomization;
@end
