// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>

@interface NSInputMethodUICandidateLayoutTraits : NSObject {
@private
    double _maxLengthOfLine;
    double _spaceBetweenCandidates;
}
@property (nonatomic) double maxLengthOfLine;
@property (nonatomic) double spaceBetweenCandidates;
@end
