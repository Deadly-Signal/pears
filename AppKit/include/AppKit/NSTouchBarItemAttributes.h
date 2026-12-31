// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
#import <Foundation/NSGeometry.h>
@interface NSTouchBarItemAttributes : NSObject {
@private
    NSRect _frame;
    double _reservedWidth;
    double _alphaValue;
    double _zPosition;
}
@property NSRect frame;
@property double reservedWidth;
@property double alphaValue;
@property double zPosition;
@end
