// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSRange.h>
#import <Foundation/NSGeometry.h>

@class NSArray;
@class NSCoder;
@class NSString;
@class NSView;

typedef NS_ENUM(long long, NSTextFinderAction) {
    NSTextFinderActionShowFindInterface = 1,
    NSTextFinderActionNextMatch = 2,
    NSTextFinderActionPreviousMatch = 3,
    NSTextFinderActionReplaceAll = 4,
    NSTextFinderActionReplace = 5,
    NSTextFinderActionSetSearchString = 6
};

typedef NS_ENUM(long long, NSTextFinderStyle) {
    NSTextFinderStyleDefault = 0,
    NSTextFinderStyleToolbar = 1
};

typedef NS_ENUM(long long, NSTextFinderMatchingType) {
    NSTextFinderMatchingTypeContains = 0,
    NSTextFinderMatchingTypeStartsWith = 1,
    NSTextFinderMatchingTypeFullWord = 2,
    NSTextFinderMatchingTypeRegularExpression = 3
};

@protocol NSTextFinderBarContainer <NSObject>
- (NSView *)findBarView;
- (NSView *)findBarViewContainer;
- (void)setFindBarView:(NSView *)view;
- (void)findBarViewDidChangeHeight;
@optional
- (void)findBarView:(NSView *)view performAction:(NSTextFinderAction)action;
@end

@protocol NSTextFinderClient <NSObject>
- (NSString *)string;
- (NSRange)selectedRange;
- (void)setSelectedRange:(NSRange)range;
- (void)scrollRangeToVisible:(NSRange)range;
- (BOOL)shouldReplaceCharactersInRange:(NSRange)range
                            withString:(NSString *)string;
- (void)replaceCharactersInRange:(NSRange)range
                      withString:(NSString *)string;
@optional
- (NSArray *)selectedRanges;
- (void)setSelectedRanges:(NSArray *)ranges;
- (NSView *)contentViewAtIndex:(NSUInteger)index effectiveCharacterRange:(NSRange *)range;
- (NSRange)firstRectForCharacterRange:(NSRange)range;
@end

@interface NSTextFinder : NSObject <NSCoding> {
@private
    id _client;
    id _content;
    id<NSTextFinderBarContainer> _container;
    unsigned long long _style;
    signed char _incrementalEnabled;
    signed char _shouldDim;
}
@property (assign) id<NSTextFinderClient> client;
@property (assign) id<NSTextFinderBarContainer> findBarContainer;
@property BOOL findIndicatorNeedsUpdate;
@property (getter=isIncrementalSearchingEnabled) BOOL incrementalSearchingEnabled;
@property BOOL incrementalSearchingShouldDimContentView;
@property (readonly, copy) NSArray *incrementalMatchRanges;
@property (copy) NSString *searchString;
@property (copy) NSString *replacementString;
@property unsigned long long searchOptions;
@property NSTextFinderMatchingType matchingType;
@property (readonly) NSView *findBarView;
@property (readonly) NSView *findBarViewContainer;
@property NSTextFinderStyle preferredTextFinderStyle;
- (void)performAction:(NSTextFinderAction)action;
- (BOOL)validateAction:(NSTextFinderAction)action;
- (void)performTextFinderAction:(id)sender;
- (void)cancelFindIndicator;
- (void)noteClientStringWillChange;
- (void)replaceAll;
- (void)encodeWithCoder:(NSCoder *)coder;
- (instancetype)initWithCoder:(NSCoder *)coder;
+ (void)drawIncrementalMatchHighlightInRect:(NSRect)rect;
@end
