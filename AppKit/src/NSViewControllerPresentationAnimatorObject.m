// SPDX-License-Identifier: MIT
#import <AppKit/NSViewControllerPresentationAnimatorObject.h>
#import <AppKit/NSViewController.h>
#import <AppKit/NSView.h>

@implementation NSViewControllerPresentationAnimatorObject
- (NSViewController *)fromViewController { return _fromViewController; }
- (void)setFromViewController:(NSViewController *)value { _fromViewController = value; }
- (NSViewController *)toViewController { return _toViewController; }
- (void)setToViewController:(NSViewController *)value { _toViewController = value; }
- (void (^)(void))completionHandler { return _completionHandler; }
- (void)setCompletionHandler:(void (^)(void))value { _completionHandler = [value copy]; }
- (void)animatePresentationOfViewController:(NSViewController *)controller fromViewController:(NSViewController *)fromController
{
    self.toViewController = controller;
    self.fromViewController = fromController;
    NSView *parent = fromController.view;
    NSView *child = controller.view;
    if (parent && child && child.superview != parent) {
        NSRect bounds = parent.bounds;
        child.frame = bounds;
        [parent addSubview:child];
    }
    if (self.completionHandler) self.completionHandler();
}
- (void)animateDismissalOfViewController:(NSViewController *)controller fromViewController:(NSViewController *)fromController
{
    self.toViewController = controller;
    self.fromViewController = fromController;
    [controller.view removeFromSuperview];
    if (self.completionHandler) self.completionHandler();
}
@end
