// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSGeometry.h>

@interface NSTableViewStyleData : NSObject <NSCopying> {
@private
    long long _effectiveStyle;
    long long _rowSizeStyle;
    double _rowHeight;
    double _groupRowHeight;
    double _headerHeight;
    NSSize _intercellSpacing;
    double _intergroupSpacing;
    double _topPadding;
    double _bottomPadding;
    signed char _wantsUniformInsetsForSingleColumn;
    double _rowContentPadding;
    double _rowContentInset;
    double _rowBackgroundInset;
    double _cornerRadius;
    long long _selectionMaterial;
    double _rowActionsGroupSpacing;
    double _rowActionButtonSpacing;
    double _rowActionButtonCornerRadius;
    double _indentationPerLevel;
    double _disclosureButtonLeadingSpacing;
    double _disclosureButtonWidth;
    double _disclosureButtonTrailingSpacing;
    signed char _wantsSolariumAppearance;
}
- (instancetype)initWithEffectiveStyle:(NSInteger)style;
- (instancetype)initWithEffectiveStyle:(NSInteger)style rowSizeStyle:(NSInteger)rowSizeStyle;
- (instancetype)initWithEffectiveStyle:(NSInteger)style wantsSolariumAppearance:(BOOL)appearance;
- (instancetype)initWithEffectiveStyle:(NSInteger)style rowSizeStyle:(NSInteger)rowSizeStyle wantsSolariumAppearance:(BOOL)appearance;
+ (instancetype)defaultStyleData;
@property NSInteger effectiveStyle;
@property NSInteger rowSizeStyle;
@property (nonatomic, readonly) NSInteger tableViewStyle;
@property (nonatomic, readonly) BOOL hasInsetContent;
@property (nonatomic, readonly) BOOL hasPaddedContent;
@property (nonatomic, readonly) BOOL isSourceList;
@property double rowHeight;
@property double groupRowHeight;
@property double headerHeight;
@property NSSize intercellSpacing;
@property double intergroupSpacing;
@property double topPadding;
@property double bottomPadding;
@property (nonatomic) BOOL wantsUniformInsetsForSingleColumn;
@property double rowContentPadding;
@property double rowContentInset;
@property double rowBackgroundInset;
@property double cornerRadius;
@property NSInteger selectionMaterial;
@property double rowActionsGroupSpacing;
@property double rowActionButtonSpacing;
@property double rowActionButtonCornerRadius;
@property double indentationPerLevel;
@property double disclosureButtonLeadingSpacing;
@property double disclosureButtonWidth;
@property double disclosureButtonTrailingSpacing;
@property BOOL wantsSolariumAppearance;
@end
