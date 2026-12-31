// SPDX-License-Identifier: MIT
#import <AppKit/NSTableViewStyleData.h>
#import <math.h>

static double NSTableStyleValidMetric(double value)
{
    return isfinite(value) && value >= 0.0 ? value : 0.0;
}

@implementation NSTableViewStyleData
+ (instancetype)defaultStyleData
{
    return [[self alloc] initWithEffectiveStyle:0];
}
- (instancetype)initWithEffectiveStyle:(NSInteger)style
{
    return [self initWithEffectiveStyle:style rowSizeStyle:0];
}
- (instancetype)initWithEffectiveStyle:(NSInteger)style rowSizeStyle:(NSInteger)rowSizeStyle
{
    return [self initWithEffectiveStyle:style rowSizeStyle:rowSizeStyle
                wantsSolariumAppearance:NO];
}
- (instancetype)initWithEffectiveStyle:(NSInteger)style wantsSolariumAppearance:(BOOL)appearance
{
    return [self initWithEffectiveStyle:style rowSizeStyle:0
                wantsSolariumAppearance:appearance];
}
- (instancetype)initWithEffectiveStyle:(NSInteger)style
                          rowSizeStyle:(NSInteger)rowSizeStyle
              wantsSolariumAppearance:(BOOL)appearance
{
    self = [super init];
    if (self != nil) {
        _effectiveStyle = style;
        _rowSizeStyle = rowSizeStyle;
        _rowHeight = 17.0;
        _groupRowHeight = 17.0;
        _headerHeight = 17.0;
        _intercellSpacing = NSMakeSize(3.0, 2.0);
        _rowActionsGroupSpacing = 8.0;
        _rowActionButtonSpacing = 4.0;
        _rowActionButtonCornerRadius = 5.0;
        _indentationPerLevel = 16.0;
        _wantsSolariumAppearance = appearance;
    }
    return self;
}
- (NSInteger)effectiveStyle { return _effectiveStyle; }
- (void)setEffectiveStyle:(NSInteger)value { _effectiveStyle = value; }
- (NSInteger)rowSizeStyle { return _rowSizeStyle; }
- (void)setRowSizeStyle:(NSInteger)value { _rowSizeStyle = value; }
- (NSInteger)tableViewStyle { return _effectiveStyle; }
- (BOOL)hasInsetContent
{
    // TODO: Verify any additional inset-content effective-style values against
    // Tahoe; only styles 2 and 3 have measured evidence, so do not guess.
    return _effectiveStyle == 2 || _effectiveStyle == 3;
}
- (BOOL)hasPaddedContent { return _rowContentPadding > 0.0; }
- (BOOL)isSourceList { return _effectiveStyle == 1; }
#define STYLE_METRIC(getter, setter, field) \
- (double)getter { return field; } \
- (void)setter:(double)value { field = NSTableStyleValidMetric(value); }
STYLE_METRIC(rowHeight, setRowHeight, _rowHeight)
STYLE_METRIC(groupRowHeight, setGroupRowHeight, _groupRowHeight)
STYLE_METRIC(headerHeight, setHeaderHeight, _headerHeight)
STYLE_METRIC(intergroupSpacing, setIntergroupSpacing, _intergroupSpacing)
STYLE_METRIC(topPadding, setTopPadding, _topPadding)
STYLE_METRIC(bottomPadding, setBottomPadding, _bottomPadding)
STYLE_METRIC(rowContentPadding, setRowContentPadding, _rowContentPadding)
STYLE_METRIC(rowContentInset, setRowContentInset, _rowContentInset)
STYLE_METRIC(rowBackgroundInset, setRowBackgroundInset, _rowBackgroundInset)
STYLE_METRIC(cornerRadius, setCornerRadius, _cornerRadius)
STYLE_METRIC(rowActionsGroupSpacing, setRowActionsGroupSpacing, _rowActionsGroupSpacing)
STYLE_METRIC(rowActionButtonSpacing, setRowActionButtonSpacing, _rowActionButtonSpacing)
STYLE_METRIC(rowActionButtonCornerRadius, setRowActionButtonCornerRadius, _rowActionButtonCornerRadius)
STYLE_METRIC(indentationPerLevel, setIndentationPerLevel, _indentationPerLevel)
STYLE_METRIC(disclosureButtonLeadingSpacing, setDisclosureButtonLeadingSpacing, _disclosureButtonLeadingSpacing)
STYLE_METRIC(disclosureButtonWidth, setDisclosureButtonWidth, _disclosureButtonWidth)
STYLE_METRIC(disclosureButtonTrailingSpacing, setDisclosureButtonTrailingSpacing, _disclosureButtonTrailingSpacing)
#undef STYLE_METRIC
- (NSSize)intercellSpacing { return _intercellSpacing; }
- (void)setIntercellSpacing:(NSSize)value
{
    _intercellSpacing = NSMakeSize(NSTableStyleValidMetric(value.width),
                                   NSTableStyleValidMetric(value.height));
}
- (BOOL)wantsUniformInsetsForSingleColumn { return _wantsUniformInsetsForSingleColumn; }
- (void)setWantsUniformInsetsForSingleColumn:(BOOL)value { _wantsUniformInsetsForSingleColumn = value != NO; }
- (NSInteger)selectionMaterial { return _selectionMaterial; }
- (void)setSelectionMaterial:(NSInteger)value { _selectionMaterial = value; }
- (BOOL)wantsSolariumAppearance { return _wantsSolariumAppearance; }
- (void)setWantsSolariumAppearance:(BOOL)value { _wantsSolariumAppearance = value != NO; }
- (id)copyWithZone:(NSZone *)zone
{
    NSTableViewStyleData *copy = [[[self class] allocWithZone:zone] init];
    copy->_effectiveStyle = _effectiveStyle;
    copy->_rowSizeStyle = _rowSizeStyle;
    copy->_rowHeight = _rowHeight;
    copy->_groupRowHeight = _groupRowHeight;
    copy->_headerHeight = _headerHeight;
    copy->_intercellSpacing = _intercellSpacing;
    copy->_intergroupSpacing = _intergroupSpacing;
    copy->_topPadding = _topPadding;
    copy->_bottomPadding = _bottomPadding;
    copy->_wantsUniformInsetsForSingleColumn = _wantsUniformInsetsForSingleColumn;
    copy->_rowContentPadding = _rowContentPadding;
    copy->_rowContentInset = _rowContentInset;
    copy->_rowBackgroundInset = _rowBackgroundInset;
    copy->_cornerRadius = _cornerRadius;
    copy->_selectionMaterial = _selectionMaterial;
    copy->_rowActionsGroupSpacing = _rowActionsGroupSpacing;
    copy->_rowActionButtonSpacing = _rowActionButtonSpacing;
    copy->_rowActionButtonCornerRadius = _rowActionButtonCornerRadius;
    copy->_indentationPerLevel = _indentationPerLevel;
    copy->_disclosureButtonLeadingSpacing = _disclosureButtonLeadingSpacing;
    copy->_disclosureButtonWidth = _disclosureButtonWidth;
    copy->_disclosureButtonTrailingSpacing = _disclosureButtonTrailingSpacing;
    copy->_wantsSolariumAppearance = _wantsSolariumAppearance;
    return copy;
}
@end
