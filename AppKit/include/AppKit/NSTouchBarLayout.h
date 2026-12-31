// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
#import <Foundation/NSGeometry.h>
#import <Foundation/NSArray.h>
@interface NSTouchBarLayout : NSObject {
@private id _barLayout;
    double _centerX;
}
@property double visualCenterX;
@property double defaultItemPadding;
@property signed char enforcesUniformHeight;
@property (getter=isCenterPrincipal) signed char centerIsPrincipal;
@property long long accessoryUserInterfaceLayoutDirection;
@property long long itemUserInterfaceLayoutDirection;
@property double standardCenterWidth;
@property double leadingWidgetWidth;
@property signed char allowsSingleItemClipping;
@property signed char centerRequiresTrueCenterLayout;
@property signed char overlayRequiresTrueCenterLayout;
@property signed char overflowPreventsReflow;
@property signed char overflowRequired;
+ (instancetype)touchBarLayoutWithVisualCenterX:(double)x;
+ (instancetype)toolbarLayoutWithVisualCenterX:(double)x;
- (instancetype)initWithVisualCenterX:(double)x;
- (NSArray *)attributesOfItems:(NSArray *)items centerItems:(NSArray *)centerItems givenSize:(NSSize)size;
- (void)items:(NSArray *)items centerItems:(NSArray *)centerItems minSize:(NSSize *)minSize maxSize:(NSSize *)maxSize;
- (double)layout:(id)layout visualCenterXForCenterItems:(NSArray *)items;
@end
