// SPDX-License-Identifier: MIT
#import <AppKit/NSInputMethodUICandidateLayoutTraits.h>

@implementation NSInputMethodUICandidateLayoutTraits
- (double)maxLengthOfLine { return _maxLengthOfLine; }
- (void)setMaxLengthOfLine:(double)value { _maxLengthOfLine = value; }
- (double)spaceBetweenCandidates { return _spaceBetweenCandidates; }
- (void)setSpaceBetweenCandidates:(double)value { _spaceBetweenCandidates = value; }
@end
