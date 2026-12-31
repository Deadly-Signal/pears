// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSViewController.h>

@class NSButton;
@class NSImage;
@class NSStackView;
@class NSTextField;

@interface NSNavSharedServerController : NSViewController {
@private
    NSString *_statusText;
    NSString *_serverName;
    NSImage *_serverIcon;
    NSString *_userName;
    int _connectionState;
    NSButton *_connectAsButton;
    NSButton *_shareScreenButton;
    NSTextField *_serverNameTextField;
    NSTextField *_connectingTextField;
    signed char _isBannerView;
    signed char _isRemoteDisc;
    signed char _isUsingDisc;
    signed char _isWaitingForDisc;
    unsigned int _watchingFrameChanges : 1;
    unsigned int _reserved2 : 31;
    NSStackView *controlsStack;
}
@property (weak) NSStackView *controlsStack;
@property (copy) NSString *serverName;
@property (retain) NSImage *serverIcon;
@property (copy) NSString *statusText;
@property signed char isBannerView;
@property (getter=isRemoteDisc) signed char remoteDisc;
@property (getter=isUsingDisc) signed char usingDisc;
@property (getter=isWaitingForDisc) signed char waitingForDisc;
@property (readonly) NSButton *connectAsButton;
@property (readonly) NSButton *shareScreenButton;
@property (copy) NSString *userName;
@property int connectionState;
- (instancetype)initAsSharedServerView;
- (instancetype)initAsSharedServerBannerView;
- (void)updateStatus;
- (void)updateButtonVisibilityState;
- (void)updateConnectAsButtonForConnectionState:(int)state;
- (void)updateStatusTextForConnectionState:(int)state userName:(id)name;
- (void)_frameChangedOnText:(id)text;
@end
