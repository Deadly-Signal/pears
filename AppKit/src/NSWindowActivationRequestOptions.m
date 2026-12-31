// SPDX-License-Identifier: MIT
#import <AppKit/NSWindowActivationRequestOptions.h>
#import <objc/message.h>
#import <objc/runtime.h>

@implementation NSWindowActivationRequestOptions
+ (instancetype)windowActivationRequestOptionsWithOrderingMode:(long long)mode relativeTo:(long long)relativeTo
{
    NSWindowActivationRequestOptions *options = [[self alloc] init];
    options.orderingMode = mode;
    options.relativeTo = relativeTo;
    return options;
}
+ (instancetype)windowActivationRequestOptionsWithRequestor:(id)requestor
{
    NSWindowActivationRequestOptions *options = [[self alloc] init];
    options.requestor = requestor;
    return options;
}
- (NSWindow *)requestingWindow
{
    id requestor = _requestor;
    SEL selector = @selector(window);
    return [requestor respondsToSelector:selector] ?
        ((id (*)(id, SEL))objc_msgSend)(requestor, selector) : nil;
}
- (unsigned long long)tileSpaceToJoin { return 0; }
- (id)requestor { return _requestor; }
- (void)setRequestor:(id)value { _requestor = value; }
#define PEARS_BOOL_ACCESSOR(name, CAP, field) \
- (signed char)name { return field; } \
- (void)set##CAP:(signed char)value { field = value; }
PEARS_BOOL_ACCESSOR(becomeKey, BecomeKey, _becomeKey)
PEARS_BOOL_ACCESSOR(allowAnimation, AllowAnimation, _allowAnimation)
PEARS_BOOL_ACCESSOR(recalculateKeyWindow, RecalculateKeyWindow, _recalculateKeyWindow)
PEARS_BOOL_ACCESSOR(forDockMiniaturize, ForDockMiniaturize, _forDockMiniaturize)
PEARS_BOOL_ACCESSOR(preferConditionalOrdering, PreferConditionalOrdering, _preferConditionalOrdering)
PEARS_BOOL_ACCESSOR(needsSheetAnimation, NeedsSheetAnimation, _needsSheetAnimation)
PEARS_BOOL_ACCESSOR(uninhibitedOrdering, UninhibitedOrdering, _uninhibitedOrdering)
PEARS_BOOL_ACCESSOR(synchronizingOrderingGroupVisibility, SynchronizingOrderingGroupVisibility, _synchronizingOrderingGroupVisibility)
PEARS_BOOL_ACCESSOR(forHideUnhide, ForHideUnhide, _forHideUnhide)
#undef PEARS_BOOL_ACCESSOR
- (unsigned long long)preferredPresentationStyle { return _preferredPresentationStyle; }
- (void)setPreferredPresentationStyle:(unsigned long long)value { _preferredPresentationStyle = value; }
- (long long)orderingMode { return _orderingMode; }
- (void)setOrderingMode:(long long)value { _orderingMode = value; }
- (long long)relativeTo { return _relativeTo; }
- (void)setRelativeTo:(long long)value { _relativeTo = value; }
@end
