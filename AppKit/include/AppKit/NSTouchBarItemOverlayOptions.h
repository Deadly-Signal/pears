// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
#import <Foundation/NSGeometry.h>
@interface NSTouchBarItemOverlayOptions : NSObject <NSCopying> {
@private long long _type;
    NSPoint _point;
    long long _edge;
}
@property (readonly) long long type;
@property (readonly) const NSPoint *point;
@property (readonly) long long edge;
+ (instancetype)standardOptions;
+ (instancetype)overlayOptionsWithPoint:(NSPoint)point edge:(long long)edge;
+ (instancetype)popoverOptionsWithPoint:(NSPoint)point edge:(long long)edge;
- (instancetype)initWithType:(long long)type point:(const NSPoint *)point edge:(long long)edge;
@end
