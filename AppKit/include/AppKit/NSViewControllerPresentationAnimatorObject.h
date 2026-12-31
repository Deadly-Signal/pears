// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
@class NSViewController, NSView, NSBox;
@interface NSViewControllerPresentationAnimatorObject : NSObject {
@private
    NSViewController *_fromViewController;
    NSViewController *_toViewController;
    id _completionHandler;
}
@property (nonatomic, retain) NSViewController *fromViewController;
@property (nonatomic, retain) NSViewController *toViewController;
@property (nonatomic, copy) void (^completionHandler)(void);
- (void)animatePresentationOfViewController:(NSViewController *)controller fromViewController:(NSViewController *)fromController;
- (void)animateDismissalOfViewController:(NSViewController *)controller fromViewController:(NSViewController *)fromController;
@end
@interface NSViewControllerPushTransition : NSViewControllerPresentationAnimatorObject {
@private
    NSView *_dimmingView;
    NSBox *_boxView;
}
@end
