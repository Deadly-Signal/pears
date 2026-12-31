// SPDX-License-Identifier: MIT
#import <AppKit/NSProgressPanel.h>
#import <AppKit/NSButton.h>
#import <AppKit/NSTextField.h>
#import <AppKit/NSProgressIndicator.h>
#import <Foundation/NSInvocation.h>
#import <objc/message.h>
#import <objc/runtime.h>

@implementation NSProgressPanel
+ (instancetype)progressPanelWithNibName:(NSString *)name
{
    (void)name;
    NSRect rect = NSMakeRect(0, 0, 360, 96);
    return [[self alloc] initWithContentRect:rect
                                   styleMask:NSWindowStyleMaskTitled
                                     backing:NSBackingStoreBuffered defer:NO];
}
- (NSButton *)cancelButton { return _cancelButton; }
- (void)setCancelButton:(NSButton *)button { _cancelButton = button; }
- (NSTextField *)captionTextField { return _captionTextField; }
- (void)setCaptionTextField:(NSTextField *)field { _captionTextField = field; }
- (NSProgressIndicator *)progressIndicator { return _progressIndicator; }
- (void)setProgressIndicator:(NSProgressIndicator *)indicator { _progressIndicator = indicator; }
- (void)setCancellationDelegate:(id)delegate wasCancelledSelector:(SEL)selector contextInfo:(void *)info
{
    _cancellationDelegate = delegate;
    _cancellationSelector = selector;
    _cancellationContextInfo = info;
}
- (void)cancelButtonPressed:(id)sender
{
    (void)sender;
    if (_wasCancelled) return;
    _wasCancelled = 1;
    id delegate = _cancellationDelegate;
    if (delegate && _cancellationSelector && [delegate respondsToSelector:_cancellationSelector]) {
        NSMethodSignature *signature = [delegate methodSignatureForSelector:_cancellationSelector];
        if (signature.numberOfArguments == 3)
            ((void (*)(id, SEL, void *))objc_msgSend)(delegate, _cancellationSelector, _cancellationContextInfo);
        else
            ((void (*)(id, SEL))objc_msgSend)(delegate, _cancellationSelector);
    }
}
@end
