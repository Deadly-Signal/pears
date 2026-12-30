// SPDX-License-Identifier: MIT
#import <AppKit/NSSearchToolbarItem.h>
#import <AppKit/NSTextField.h>
#import <objc/message.h>
#import <objc/runtime.h>

static char PearsSearchStringKey;
static char PearsSearchPlaceholderKey;
static char PearsSearchLabelKey;

@implementation NSSearchToolbarItem
@dynamic view;
- (id)delegate { return _delegate; }
- (void)setDelegate:(id)value { _delegate = value; }
- (id)_view { return self.view; }
- (signed char)_usesNativeSearchField { return _usesNativeSearchField; }
- (signed char)_usesBridgedSearchField { return _usesBridgedSearchField; }
- (id)searchField { return self.view; }
- (void)setSearchField:(id)field { self.view = field; }
- (NSString *)stringValue
{
    id field = self.view;
    return [field respondsToSelector:@selector(stringValue)] ? [field stringValue] :
        objc_getAssociatedObject(self, &PearsSearchStringKey);
}
- (void)setStringValue:(NSString *)value
{
    id field = self.view;
    if ([field respondsToSelector:@selector(setStringValue:)])
        [field setStringValue:value];
    objc_setAssociatedObject(self, &PearsSearchStringKey, [value copy],
                             OBJC_ASSOCIATION_COPY_NONATOMIC);
}
- (NSString *)placeholderString { return objc_getAssociatedObject(self, &PearsSearchPlaceholderKey); }
- (void)setPlaceholderString:(NSString *)value
{
    objc_setAssociatedObject(self, &PearsSearchPlaceholderKey, [value copy],
                             OBJC_ASSOCIATION_COPY_NONATOMIC);
    id field = self.view;
    if ([field respondsToSelector:@selector(setPlaceholderString:)])
        [field setPlaceholderString:value];
}
// Keep a portable copy for toolbar implementations that do not expose label storage.
- (NSString *)label { return objc_getAssociatedObject(self, &PearsSearchLabelKey); }
- (void)setLabel:(NSString *)value
{
    NSString *copy = [value copy];
    objc_setAssociatedObject(self, &PearsSearchLabelKey, copy,
                             OBJC_ASSOCIATION_COPY_NONATOMIC);
    [super setLabel:copy];
}
- (id)cancelButtonTarget { return _cancelButtonTarget; }
- (void)setCancelButtonTarget:(id)value { _cancelButtonTarget = value; }
- (SEL)cancelButtonAction { return _cancelButtonAction; }
- (void)setCancelButtonAction:(SEL)value { _cancelButtonAction = value; }
- (signed char)allowsButtonRepresentation { return _allowsButtonRepresentation; }
- (void)setAllowsButtonRepresentation:(signed char)value { _allowsButtonRepresentation = value != 0; }
- (double)minimumWidthForSearchFieldRepresentation { return _minimumWidthForSearchFieldRepresentation; }
- (void)setMinimumWidthForSearchFieldRepresentation:(double)value { _minimumWidthForSearchFieldRepresentation = value; }
- (double)preferredWidthForSearchFieldRepresentation { return _preferredWidthForSearchField; }
- (void)setPreferredWidthForSearchFieldRepresentation:(double)value { _preferredWidthForSearchField = value; }
- (double)preferredWidthForSearchField { return _preferredWidthForSearchField; }
- (void)setPreferredWidthForSearchField:(double)value { _preferredWidthForSearchField = value; }
- (signed char)resignsFirstResponderWithCancel { return _resignsFirstResponderWithCancel; }
- (void)setResignsFirstResponderWithCancel:(signed char)value { _resignsFirstResponderWithCancel = value != 0; }
- (signed char)isEditing { return _isEditing; }
- (void)_bridgedSearchFieldDidBeginEditing
{
    _isEditing = 1;
}
- (void)_bridgedSearchFieldDidEndEditing
{
    _isEditing = 0;
}
- (void)beginEditing
{
    [self _bridgedSearchFieldDidBeginEditing];
    id field = self.searchField;
    if ([field respondsToSelector:@selector(selectText:)]) [field selectText:self];
}
- (void)endEditing
{
    [self _bridgedSearchFieldDidEndEditing];
    id field = self.searchField;
    if ([field respondsToSelector:@selector(resignFirstResponder)])
        [field resignFirstResponder];
}
- (void)beginSearchInteraction { [self beginEditing]; }
- (void)beginSearchSession { [self beginEditing]; }
- (void)endSearchInteraction { [self endEditing]; }
- (void)endSearchSession { [self endEditing]; }
- (void)cancel
{
    [self setStringValue:@""];
    id target = _cancelButtonTarget ?: self.target;
    SEL action = _cancelButtonAction ?: self.action;
    if (target && action && [target respondsToSelector:action])
        ((void (*)(id, SEL, id))objc_msgSend)(target, action, self);
    if (_resignsFirstResponderWithCancel) [self endEditing];
}
@end
