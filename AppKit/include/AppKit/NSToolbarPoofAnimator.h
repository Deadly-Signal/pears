// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSView.h>

@class NSPoofView;
@interface NSToolbarPoofAnimator : NSObject {
@private
    NSWindow *_poofWindow;
    NSPoofView *_poofWindowImageView;
    NSToolbarPoofAnimator *_selfRetainedPoof;
    NSDictionary *_callbackInfo;
}
@property (nonatomic, strong) NSToolbarPoofAnimator *selfRetainedPoof;
+ (void)runPoofAtPoint:(NSPoint)point;
+ (void)runPoofAtPoint:(NSPoint)point withSize:(NSSize)size callbackInfo:(NSDictionary *)info;
- (instancetype)initAtPoint:(NSPoint)point withSize:(NSSize)size callbackInfo:(NSDictionary *)info;
- (void)runPoof;
@end
