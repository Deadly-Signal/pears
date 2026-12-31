// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <CoreGraphics/CGGeometry.h>
@class NSArray;
@class NSViewController;
@class NSTouchBarInputMethodCandidate;
@class NSTouchBarInputMethodCandidateList;
@class NSInputMethodUICandidateItemLayout;
@class NSInputMethodUICandidateLayoutTraits;
@class NSInputMethodUIScrubberView;

@interface NSInputMethodUICandidateTouchBarItemController : NSObject {
@private
    double _touchBarItemWidth;
    NSInputMethodUIScrubberView *_view;
    NSViewController *_viewController;
    signed char _showsChevron;
    double _annotationFontSize;
    long long _annotationType;
    id _delegate;
    double _fixedWidth;
    NSInputMethodUICandidateItemLayout *_itemLayout;
    NSInputMethodUICandidateLayoutTraits *_layoutTraits;
    unsigned long long _numberOfFixedWidthCandidates;
    NSTouchBarInputMethodCandidate *_selectedCandidate;
    long long _style;
    NSTouchBarInputMethodCandidateList *_candidateList;
    NSInputMethodUIScrubberView *_scrubberView;
}
@property (retain, nonatomic) NSInputMethodUIScrubberView *scrubberView;
@property (nonatomic) double annotationFontSize;
@property (nonatomic) long long annotationType;
@property (weak, nonatomic) id delegate;
@property (nonatomic) double fixedWidth;
@property (nonatomic) double fontSize;
@property (retain, nonatomic) NSInputMethodUICandidateItemLayout *itemLayout;
@property (retain, nonatomic) NSInputMethodUICandidateLayoutTraits *layoutTraits;
@property (nonatomic) unsigned long long numberOfFixedWidthCandidates;
@property (retain, nonatomic) NSTouchBarInputMethodCandidate *selectedCandidate;
@property (nonatomic) signed char showsChevron;
@property (nonatomic) long long style;
@property (nonatomic) double touchBarItemWidth;
@property (readonly, nonatomic) NSArray *visibleCandidates;
@property (readonly, nonatomic) NSViewController *viewController;
@property (retain, nonatomic) NSTouchBarInputMethodCandidateList *candidateList;
- (void)setCandidateList:(id)list selectedCandidate:(id)candidate;
- (void)hide;
- (void)showCandidates;
- (void)updateItemLayout;
- (void)updateLayout;
- (void)updateLayoutConstraints;
- (void)updateSizeAndLayout;
- (void)updateVisualElements;
- (id)candidateItemForCandidate:(id)candidate;
- (id)fittingCandidatesForCandidates:(id)candidates;
- (double)candidateBarWidth;
- (double)precomputedWidthForChineseStringWithLength:(unsigned long long)length;
- (CGSize)preferredSizeForItem:(id)item;
- (CGRect)scrubberFrame;
- (void)didFinishInteractingWithScrubber:(id)scrubber;
- (void)scrubber:(id)scrubber didFocusCandidate:(id)candidate;
- (void)scrubber:(id)scrubber didSelectCandidate:(id)candidate;
@end
