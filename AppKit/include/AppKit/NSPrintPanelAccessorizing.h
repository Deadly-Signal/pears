// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSString.h>

@protocol NSPrintPanelAccessorizing <NSObject>
- (NSArray *)localizedSummaryItems;
@optional
- (NSArray *)keyPathsForValuesAffectingPreview;
- (NSString *)keyPathForValueForBinding:(NSString *)binding;
@end
