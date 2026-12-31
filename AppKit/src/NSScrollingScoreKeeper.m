// SPDX-License-Identifier: MIT
#import <AppKit/NSScrollingScoreKeeper.h>
@implementation _NSScrollingScoreKeeper
+ (id)scrollRecordingDataFromEventArray:(NSArray *)events { return [events copy] ?: @[]; }
+ (void)playScrollRecordingData:(id)data atWindow:(id)window location:(CGPoint)location completionHandler:(void (^)(void))handler {
    (void)data; (void)window; (void)location;
    if (handler) handler();
}
@end
