// SPDX-License-Identifier: MIT
#import <Foundation/Foundation.h>
@class _NSTextFormattingViewControllerComponentGroup, _NSTextFormattingViewControllerFormattingStyle;
@interface _NSTextFormattingViewControllerConfiguration : NSObject <NSCopying, NSSecureCoding, NSCoding> {
    NSArray *groups;
    NSArray *__formattingStyles;
    unsigned long long _controlSize;
    signed char _useVerticalLayout;
    signed char _useCenterAlignment;
    signed char _useAdditionalSpacingBetweenGroups;
    signed char isInspectorBarView;
}
@property (nonatomic) signed char _isInspectorBarView;
@property (nonatomic, readonly) signed char _hasAvailableComponents;
@property (nonatomic, readonly) NSArray<_NSTextFormattingViewControllerComponentGroup *> *groups;
@property (nonatomic, copy) NSArray<_NSTextFormattingViewControllerFormattingStyle *> *formattingStyles;
@property (nonatomic) unsigned long long _controlSize;
@property (nonatomic) signed char _useVerticalLayout;
@property (nonatomic) signed char _useCenterAlignment;
@property (nonatomic) signed char _useAdditionalSpacingBetweenGroups;
@property (nonatomic) signed char isInspectorBarView;
- (instancetype)initWithGroups:(NSArray *)groups;
- (instancetype)initWithInspectorBarClient:(id)client;
- (void)_configureForInspectorBar;
@end
