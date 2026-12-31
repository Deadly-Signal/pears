// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/Foundation.h>
#import <CoreGraphics/CGGeometry.h>
@interface _NSScrollingScoreKeeper : NSObject
+ (id)scrollRecordingDataFromEventArray:(NSArray *)events;
+ (void)playScrollRecordingData:(id)data atWindow:(id)window location:(CGPoint)location completionHandler:(void (^)(void))handler;
@end
