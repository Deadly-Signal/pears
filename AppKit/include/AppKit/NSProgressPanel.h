// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSPanel.h>
@class NSButton, NSTextField, NSProgressIndicator;
@interface NSProgressPanel : NSPanel {
@private
    NSButton *_cancelButton;
    NSTextField *_captionTextField;
    NSProgressIndicator *_progressIndicator;
    id _cancellationDelegate;
    SEL _cancellationSelector;
    void *_cancellationContextInfo;
    signed char _wasCancelled;
}
+ (instancetype)progressPanelWithNibName:(NSString *)name;
@property (nonatomic, retain) NSButton *cancelButton;
@property (nonatomic, retain) NSTextField *captionTextField;
@property (nonatomic, retain) NSProgressIndicator *progressIndicator;
- (void)setCancellationDelegate:(id)delegate wasCancelledSelector:(SEL)selector contextInfo:(void *)info;
- (void)cancelButtonPressed:(id)sender;
@end
