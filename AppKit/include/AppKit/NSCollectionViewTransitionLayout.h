// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSCollectionViewLayout.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSMutableDictionary.h>

@interface NSCollectionViewTransitionLayout : NSCollectionViewLayout {
@private
    NSCollectionViewLayout *_fromLayout;
    NSCollectionViewLayout *_toLayout;
    NSRect _fromVisibleBounds;
    NSRect _toVisibleBounds;
    NSSize _contentSize;
    signed char _haveValidInfos;
    double _transitionProgress;
    NSMutableDictionary *_transitionInformationsDict;
    NSMutableDictionary *_currentLayoutInfos;
    signed char _layoutIsValid;
    NSMutableArray *_disappearingLayoutAttributes;
    NSMutableArray *_appearingLayoutAttributes;
    double _accuracy;
}
@property (nonatomic) double transitionProgress;
@property (nonatomic, readonly) NSCollectionViewLayout *currentLayout;
@property (nonatomic, readonly) NSCollectionViewLayout *nextLayout;
- (instancetype)initWithCurrentLayout:(NSCollectionViewLayout *)currentLayout
                           nextLayout:(NSCollectionViewLayout *)nextLayout;
- (void)updateValue:(double)value forAnimatedKey:(id)key;
- (double)valueForAnimatedKey:(id)key;
@end
