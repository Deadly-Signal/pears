// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSView.h>
@class NSString;
@interface NSLumaReadingView : NSView {
@private
    double _luma;
}
@property signed char windowServerAware;
@property (nonatomic, copy) NSString *groupName;
@property (nonatomic) double _luma;
@property (nonatomic, readonly) double luma;
@end
