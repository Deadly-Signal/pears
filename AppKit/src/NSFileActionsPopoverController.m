// SPDX-License-Identifier: MIT
#import <AppKit/NSFileActionsPopoverController.h>
#import <Foundation/NSDictionary.h>

@implementation NSFileActionsPopoverController
- (instancetype)initWithFileURL:(NSURL *)url delegate:(id<NSFileActionsPopoverDelegate>)delegate {
    self = [super init];
    if (self) {
        _originalURL = [url copy];
        _fileActionsDelegate = delegate;
        _popover = [[NSPopover alloc] init];
        _popover.delegate = self;
        _popover.behavior = NSPopoverBehaviorTransient;
    }
    return self;
}
- (NSPopover *)popover { return _popover; }
- (id<NSFileActionsPopoverDelegate>)fileActionsDelegate { return _fileActionsDelegate; }
- (void)setFileActionsDelegate:(id<NSFileActionsPopoverDelegate>)delegate { _fileActionsDelegate = delegate; }
- (NSDictionary *)initialViewBridgeInfo {
    if (!_originalURL) return @{};
    return @{ @"fileURL": _originalURL };
}
- (void)fileURLIsNow:(NSURL *)url {
    _originalURL = [url copy];
    id delegate = _fileActionsDelegate;
    if ([delegate respondsToSelector:@selector(fileActionsPopoverController:didChangeURL:)])
        [delegate fileActionsPopoverController:self didChangeURL:_originalURL];
}
- (void)viewControllerDidFinishUp {
    id delegate = _fileActionsDelegate;
    if ([delegate respondsToSelector:@selector(fileActionsPopoverControllerDidFinish:)])
        [delegate fileActionsPopoverControllerDidFinish:self];
    [_popover close];
}
- (void)warmUpWithPopoverPresentationBlock:(void (^)(NSPopover *))block {
    if (_popoverHasWarmedUp) return;
    _popoverHasWarmedUp = 1;
    if (_popover.contentViewController == nil)
        _popover.contentSize = NSMakeSize(320, 180);
    if (block) block(_popover);
}
- (BOOL)popoverShouldClose:(NSPopover *)popover { (void)popover; return YES; }
@end
