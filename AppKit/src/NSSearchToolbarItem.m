// SPDX-License-Identifier: MIT
#import <AppKit/NSSearchToolbarItem.h>
#import <AppKit/NSTextField.h>
#import <AppKit/NSMenuItem.h>
#import <objc/message.h>
#import <objc/runtime.h>
#import <math.h>

static char PearsSearchStringKey;
static char PearsSearchPlaceholderKey;
static char PearsSearchLabelKey;

@interface NSToolbarItem (PearsSearchToolbarSynchronization)
- (void)pearsToolbarItemDidChange;
- (NSMenuItem *)_menuFormRepresentationForOverflowMenu;
@end

@implementation NSSearchToolbarItem
@dynamic view;
- (NSMenuItem *)_menuFormRepresentationForOverflowMenu
{
    NSString *title = self.label.length > 0 ? self.label :
        (self.title.length > 0 ? self.title : self.itemIdentifier);
    NSMenuItem *item = [[NSMenuItem alloc] initWithTitle:title ?: @""
        action:@selector(beginSearchInteraction) keyEquivalent:@""];
    item.target = self;
    [item setEnabled:self.isEnabled];
    if ([item respondsToSelector:@selector(setImage:)])
        [(id)item setImage:self.image];
    return item;
}
- (void)setView:(NSView *)view
{
    [super setView:view];
    // Keep values written before a search field was installed in sync with
    // the newly attached field. The associated copies remain the fallback
    // for toolbar representations that are not text fields.
    id field = view;
    NSString *string = objc_getAssociatedObject(self, &PearsSearchStringKey);
    if (string && [field respondsToSelector:@selector(setStringValue:)])
        [field setStringValue:string];
    NSString *placeholder = objc_getAssociatedObject(self, &PearsSearchPlaceholderKey);
    if (placeholder && [field respondsToSelector:@selector(setPlaceholderString:)])
        [field setPlaceholderString:placeholder];
    if ([field respondsToSelector:@selector(setDelegate:)])
        [field setDelegate:self];
    if ([field respondsToSelector:@selector(setTarget:)])
        [field setTarget:self];
    if ([field respondsToSelector:@selector(setAction:)] &&
        self.action != NULL)
        [field setAction:self.action];
    if (_preferredWidthForSearchField > 0.0)
        self.minSize = NSMakeSize(
            fmax(_minimumWidthForSearchFieldRepresentation,
                 _preferredWidthForSearchField), self.minSize.height);
}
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
        [field setStringValue:value ?: @""];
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
- (void)setMinimumWidthForSearchFieldRepresentation:(double)value
{
    _minimumWidthForSearchFieldRepresentation =
        isfinite(value) ? fmax(0.0, value) : 0.0;
    [self pearsToolbarItemDidChange];
}
- (double)preferredWidthForSearchFieldRepresentation { return _preferredWidthForSearchField; }
- (void)setPreferredWidthForSearchFieldRepresentation:(double)value
{
    _preferredWidthForSearchField = isfinite(value) ? fmax(0.0, value) : 0.0;
    if (_preferredWidthForSearchField > 0.0)
        self.minSize = NSMakeSize(
            fmax(_minimumWidthForSearchFieldRepresentation,
                 _preferredWidthForSearchField), self.minSize.height);
    [self pearsToolbarItemDidChange];
}
- (double)preferredWidthForSearchField { return _preferredWidthForSearchField; }
- (void)setPreferredWidthForSearchField:(double)value
{
    _preferredWidthForSearchField = isfinite(value) ? fmax(0.0, value) : 0.0;
    if (_preferredWidthForSearchField > 0.0)
        self.minSize = NSMakeSize(
            fmax(_minimumWidthForSearchFieldRepresentation,
                 _preferredWidthForSearchField), self.minSize.height);
    [self pearsToolbarItemDidChange];
}
- (void)setAction:(SEL)action
{
    [super setAction:action];
    id field = self.view;
    if ([field respondsToSelector:@selector(setTarget:)])
        [field setTarget:self];
    if ([field respondsToSelector:@selector(setAction:)])
        [field setAction:action];
}
- (void)setTarget:(id)target
{
    [super setTarget:target];
    id field = self.view;
    if ([field respondsToSelector:@selector(setTarget:)])
        [field setTarget:self];
}
- (signed char)resignsFirstResponderWithCancel { return _resignsFirstResponderWithCancel; }
- (void)setResignsFirstResponderWithCancel:(signed char)value { _resignsFirstResponderWithCancel = value != 0; }
- (signed char)isEditing { return _isEditing; }
- (void)_bridgedSearchFieldDidBeginEditing
{
    if (_isEditing)
        return;
    _isEditing = 1;
    if ([_delegate respondsToSelector:@selector(searchToolbarItemDidBeginEditing:)])
        ((void (*)(id, SEL, id))objc_msgSend)(
            _delegate, @selector(searchToolbarItemDidBeginEditing:), self);
}
- (void)_bridgedSearchFieldDidEndEditing
{
    if (!_isEditing)
        return;
    _isEditing = 0;
    if ([_delegate respondsToSelector:@selector(searchToolbarItemDidEndEditing:)])
        ((void (*)(id, SEL, id))objc_msgSend)(
            _delegate, @selector(searchToolbarItemDidEndEditing:), self);
}
- (void)updateVisualStateForEditingBegan
{
    _isEditing = 1;
    [self pearsToolbarItemDidChange];
}
- (void)updateVisualStateForEditingEnded
{
    _isEditing = 0;
    [self pearsToolbarItemDidChange];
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
- (void)beginSearchInteraction
{
    id view = self.view;
    if ([view respondsToSelector:@selector(beginSearchInteraction)])
        [view beginSearchInteraction];
    else
        [self beginEditing];
}
- (void)beginSearchSession { [self beginEditing]; }
- (void)endSearchInteraction
{
    id view = self.view;
    if ([view respondsToSelector:@selector(endSearchInteraction)])
        [view endSearchInteraction];
    else
        [self endEditing];
}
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
