// SPDX-License-Identifier: MIT
#import <AppKit/NSInputMethodUICandidateTouchBarItemController.h>
#import <Foundation/NSNumber.h>
#import <AppKit/NSInputMethodUICandidateItemLayout.h>
#import <AppKit/NSInputMethodUICandidateLayoutTraits.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSString.h>
#import <objc/message.h>

@implementation NSInputMethodUICandidateTouchBarItemController
- (instancetype)init
{
    self = [super init];
    if (self) {
        _itemLayout = [[NSInputMethodUICandidateItemLayout alloc] init];
        _layoutTraits = [[NSInputMethodUICandidateLayoutTraits alloc] init];
    }
    return self;
}
- (NSInputMethodUIScrubberView *)scrubberView { return _scrubberView ?: _view; }
- (void)setScrubberView:(id)value { _scrubberView = value; _view = value; }
- (double)annotationFontSize { return _annotationFontSize; }
- (void)setAnnotationFontSize:(double)value { _annotationFontSize = value; }
- (long long)annotationType { return _annotationType; }
- (void)setAnnotationType:(long long)value { _annotationType = value; }
- (id)delegate { return _delegate; }
- (void)setDelegate:(id)value { _delegate = value; }
- (double)fixedWidth { return _fixedWidth; }
- (void)setFixedWidth:(double)value { _fixedWidth = value; }
- (double)fontSize { return _annotationFontSize; }
- (void)setFontSize:(double)value { _annotationFontSize = value; }
- (NSInputMethodUICandidateItemLayout *)itemLayout { return _itemLayout; }
- (void)setItemLayout:(id)value { _itemLayout = value; }
- (NSInputMethodUICandidateLayoutTraits *)layoutTraits { return _layoutTraits; }
- (void)setLayoutTraits:(id)value { _layoutTraits = value; }
- (unsigned long long)numberOfFixedWidthCandidates { return _numberOfFixedWidthCandidates; }
- (void)setNumberOfFixedWidthCandidates:(unsigned long long)value { _numberOfFixedWidthCandidates = value; }
- (id)selectedCandidate { return _selectedCandidate; }
- (void)setSelectedCandidate:(id)value { _selectedCandidate = value; }
- (signed char)showsChevron { return _showsChevron; }
- (void)setShowsChevron:(signed char)value { _showsChevron = value; }
- (long long)style { return _style; }
- (void)setStyle:(long long)value { _style = value; }
- (double)touchBarItemWidth { return _touchBarItemWidth; }
- (void)setTouchBarItemWidth:(double)value { _touchBarItemWidth = value; }
- (id)candidateList { return _candidateList; }
- (void)setCandidateList:(id)value { _candidateList = value; }
- (id)viewController { return _viewController; }
- (NSArray *)visibleCandidates
{
    id list = _candidateList;
    for (NSString *name in @[@"candidates", @"visibleCandidates"])
        if ([list respondsToSelector:NSSelectorFromString(name)])
            return ((id (*)(id, SEL))objc_msgSend)(list, NSSelectorFromString(name));
    return @[];
}
- (void)setCandidateList:(id)list selectedCandidate:(id)candidate
{
    self.candidateList = list;
    self.selectedCandidate = candidate;
}
- (void)hide
{
    SEL selector = sel_registerName("hide");
    id view = self.scrubberView;
    if ([view respondsToSelector:selector]) ((void (*)(id, SEL))objc_msgSend)(view, selector);
}
- (void)showCandidates
{
    id view = self.scrubberView;
    SEL selector = sel_registerName("setCandidates:");
    if ([view respondsToSelector:selector])
        ((void (*)(id, SEL, id))objc_msgSend)(view, selector, self.visibleCandidates);
    selector = sel_registerName("show");
    if ([view respondsToSelector:selector]) ((void (*)(id, SEL))objc_msgSend)(view, selector);
    [self updateLayout];
}
- (void)updateItemLayout
{
    [_itemLayout clearCache];
    SEL selector = sel_registerName("updateItemLayout");
    id view = _scrubberView;
    if ([view respondsToSelector:selector])
        ((void (*)(id, SEL))objc_msgSend)(view, selector);
}
- (void)updateLayout { [self updateItemLayout]; }
- (void)updateLayoutConstraints { [self updateLayout]; }
- (void)updateSizeAndLayout { [self updateLayout]; }
- (void)updateVisualElements { [self updateLayout]; }
- (id)candidateItemForCandidate:(id)candidate { return candidate; }
- (id)fittingCandidatesForCandidates:(id)candidates { return candidates ?: @[]; }
- (double)candidateBarWidth { return _touchBarItemWidth > 0 ? _touchBarItemWidth : _fixedWidth; }
- (double)precomputedWidthForChineseStringWithLength:(unsigned long long)length
{
    return (double)length * (_annotationFontSize > 0 ? _annotationFontSize : 16.0);
}
- (CGSize)preferredSizeForItem:(id)item
{
    SEL selector = sel_registerName("size");
    if ([item respondsToSelector:selector])
        return ((CGSize (*)(id, SEL))objc_msgSend)(item, selector);
    return CGSizeMake(_fixedWidth, _annotationFontSize);
}
- (CGRect)scrubberFrame
{
    SEL selector = sel_registerName("frame");
    id view = self.scrubberView;
    return [view respondsToSelector:selector] ? ((CGRect (*)(id, SEL))objc_msgSend)(view, selector) : CGRectZero;
}
- (void)didFinishInteractingWithScrubber:(id)scrubber { (void)scrubber; }
- (void)scrubber:(id)scrubber didFocusCandidate:(id)candidate { (void)scrubber; (void)candidate; }
- (void)scrubber:(id)scrubber didSelectCandidate:(id)candidate
{
    self.selectedCandidate = candidate;
    SEL selector = sel_registerName("candidateController:didSelectCandidate:");
    if ([_delegate respondsToSelector:selector])
        ((void (*)(id, SEL, id, id))objc_msgSend)(_delegate, selector, self, candidate);
}
@end
