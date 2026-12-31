// SPDX-License-Identifier: MIT
#import <AppKit/NSTextFormattingViewControllerConfiguration.h>
#import <AppKit/NSTextFormattingViewControllerComponentGroup.h>

@implementation _NSTextFormattingViewControllerConfiguration
+ (BOOL)supportsSecureCoding { return YES; }
- (instancetype)init { return [self initWithGroups:@[]]; }
- (instancetype)initWithGroups:(NSArray *)items {
    if ((self = [super init])) {
        groups = [items copy] ?: @[];
        __formattingStyles = @[];
        _controlSize = 0;
    }
    return self;
}
- (instancetype)initWithInspectorBarClient:(id)client { (void)client; self = [self init]; if (self) [self _configureForInspectorBar]; return self; }
- (NSArray *)groups { return groups; }
- (NSArray *)formattingStyles { return __formattingStyles; }
- (void)setFormattingStyles:(NSArray *)styles { __formattingStyles = [styles copy] ?: @[]; }
- (unsigned long long)_controlSize { return _controlSize; }
- (void)set_controlSize:(unsigned long long)value { _controlSize = value; }
- (signed char)_useVerticalLayout { return _useVerticalLayout; }
- (void)set_useVerticalLayout:(signed char)value { _useVerticalLayout = value != 0; }
- (signed char)_useCenterAlignment { return _useCenterAlignment; }
- (void)set_useCenterAlignment:(signed char)value { _useCenterAlignment = value != 0; }
- (signed char)_useAdditionalSpacingBetweenGroups { return _useAdditionalSpacingBetweenGroups; }
- (void)set_useAdditionalSpacingBetweenGroups:(signed char)value { _useAdditionalSpacingBetweenGroups = value != 0; }
- (signed char)isInspectorBarView { return isInspectorBarView; }
- (void)setIsInspectorBarView:(signed char)value { isInspectorBarView = value != 0; }
- (signed char)_isInspectorBarView { return isInspectorBarView; }
- (void)set_isInspectorBarView:(signed char)value { isInspectorBarView = value != 0; }
- (signed char)_hasAvailableComponents {
    for (id group in self.groups) if ([[group components] count] != 0) return 1;
    return 0;
}
- (void)_configureForInspectorBar {
    isInspectorBarView = 1;
    _useCenterAlignment = 1;
    _useAdditionalSpacingBetweenGroups = 1;
}
- (id)copyWithZone:(NSZone *)zone {
    (void)zone;
    _NSTextFormattingViewControllerConfiguration *copy = [[self class] alloc];
    copy = [copy initWithGroups:self.groups];
    copy.formattingStyles = self.formattingStyles;
    copy._controlSize = _controlSize;
    copy._useVerticalLayout = _useVerticalLayout;
    copy._useCenterAlignment = _useCenterAlignment;
    copy._useAdditionalSpacingBetweenGroups = _useAdditionalSpacingBetweenGroups;
    copy.isInspectorBarView = isInspectorBarView;
    return copy;
}
- (BOOL)isEqual:(id)object {
    if (object == self) return YES;
    if (![object isKindOfClass:[self class]]) return NO;
    _NSTextFormattingViewControllerConfiguration *other = object;
    return [self.groups isEqual:other.groups] && [self.formattingStyles isEqual:other.formattingStyles] &&
        _controlSize == other->_controlSize && _useVerticalLayout == other->_useVerticalLayout &&
        _useCenterAlignment == other->_useCenterAlignment &&
        _useAdditionalSpacingBetweenGroups == other->_useAdditionalSpacingBetweenGroups &&
        isInspectorBarView == other->isInspectorBarView;
}
- (NSUInteger)hash { return self.groups.hash ^ self.formattingStyles.hash ^ (NSUInteger)_controlSize; }
- (void)encodeWithCoder:(NSCoder *)coder {
    [coder encodeObject:self.groups forKey:@"groups"];
    [coder encodeObject:self.formattingStyles forKey:@"formattingStyles"];
    [coder encodeInt64:(int64_t)_controlSize forKey:@"controlSize"];
    [coder encodeBool:_useVerticalLayout forKey:@"vertical"];
    [coder encodeBool:_useCenterAlignment forKey:@"center"];
    [coder encodeBool:_useAdditionalSpacingBetweenGroups forKey:@"spacing"];
    [coder encodeBool:isInspectorBarView forKey:@"inspector"];
}
- (instancetype)initWithCoder:(NSCoder *)coder {
    NSSet *classes = [NSSet setWithObjects:[NSArray class], [_NSTextFormattingViewControllerComponentGroup class], nil];
    if ((self = [self initWithGroups:[coder decodeObjectOfClasses:classes forKey:@"groups"] ?: @[]])) {
        _controlSize = (unsigned long long)[coder decodeInt64ForKey:@"controlSize"];
        _useVerticalLayout = [coder decodeBoolForKey:@"vertical"];
        _useCenterAlignment = [coder decodeBoolForKey:@"center"];
        _useAdditionalSpacingBetweenGroups = [coder decodeBoolForKey:@"spacing"];
        isInspectorBarView = [coder decodeBoolForKey:@"inspector"];
        self.formattingStyles = [coder decodeObjectOfClass:[NSArray class] forKey:@"formattingStyles"];
    }
    return self;
}
@end
