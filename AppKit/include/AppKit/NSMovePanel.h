// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSPanel.h>
#import <Foundation/NSURL.h>
#import <Foundation/NSString.h>

@interface NSMovePanel : NSPanel {
@private
    NSURL *_initialURL;
    NSString *_fileName;
    id _movePopUp;
    id _movePopUpLabel;
    id _cancelButton;
    id _moveButton;
    id _parentWindow;
    void (^_completionHandler)(NSInteger);
    NSMovePanel *_retainedSelf;
}
+ (instancetype)movePanel;
@property (nonatomic, copy) NSString *fileName;
@property (nonatomic, retain) NSURL *initialURL;
@property (nonatomic, readonly, retain) NSURL *finalURL;
@property (nonatomic, retain) NSURL *directoryURL;
@property (nonatomic, copy) NSString *prompt;
- (void)beginSheetModalForWindow:(id)window
               completionHandler:(void (^)(NSInteger result))handler;
- (void)beginWithCompletionHandler:(void (^)(NSInteger result))handler;
- (void)ok:(id)sender;
- (void)cancel:(id)sender;
@end
