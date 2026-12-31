// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSAccessibilityElement.h>
@interface NSSplitViewSplitter : NSAccessibilityElement {
@private
    long long _index;
}
+ (instancetype)splitterWithIndex:(NSInteger)index parent:(id)parent;
- (instancetype)initWithIndex:(NSInteger)index parent:(id)parent;
- (NSInteger)index;
@end
