// SPDX-License-Identifier: MIT
#import <AppKit/NSClipView.h>
#import <AppKit/NSNavSharedServerController.h>
#import <AppKit/NSButton.h>
#import <AppKit/NSImage.h>
#import <AppKit/NSStackView.h>
#import <AppKit/NSTextField.h>

@implementation NSNavSharedServerController
- (void)_installStandaloneControls
{
    NSTextField *serverName = [NSTextField textFieldWithString:@""];
    NSTextField *status = [NSTextField textFieldWithString:@""];
    NSButton *connect = [[NSButton alloc] initWithFrame:NSZeroRect];
    NSButton *share = [[NSButton alloc] initWithFrame:NSZeroRect];
    connect.title = @"Connect As…";
    share.title = @"Share Screen";
    connect.enabled = YES;
    share.enabled = YES;
    NSStackView *stack = [NSStackView stackViewWithViews:
        @[serverName, status, connect, share]];
    stack.orientation = NSUserInterfaceLayoutOrientationVertical;
    _serverNameTextField = serverName;
    _connectingTextField = status;
    _connectAsButton = connect;
    _shareScreenButton = share;
    self.controlsStack = stack;
    self.view = stack;
    // TODO: Bind actions after the navigation service defines its connection
    // and screen-sharing request contract.
}
- (instancetype)initAsSharedServerView
{
    self = [super init];
    if (self != nil) {
        _isBannerView = NO;
        [self _installStandaloneControls];
        [self updateButtonVisibilityState];
        [self updateStatus];
    }
    return self;
}
- (instancetype)initAsSharedServerBannerView
{
    self = [super init];
    if (self != nil) {
        _isBannerView = YES;
        [self _installStandaloneControls];
        [self updateButtonVisibilityState];
        [self updateStatus];
    }
    return self;
}
- (NSString *)statusText { return _statusText; }
- (void)setStatusText:(NSString *)value { _statusText = [value copy]; [self updateStatus]; }
- (NSString *)serverName { return _serverName; }
- (void)setServerName:(NSString *)value { _serverName = [value copy]; _serverNameTextField.stringValue = value ?: @""; }
- (NSImage *)serverIcon { return _serverIcon; }
- (void)setServerIcon:(NSImage *)value { _serverIcon = value; }
- (NSString *)userName { return _userName; }
- (void)setUserName:(NSString *)value { _userName = [value copy]; [self updateStatus]; }
- (int)connectionState { return _connectionState; }
- (void)setConnectionState:(int)value { _connectionState = value; [self updateConnectAsButtonForConnectionState:value]; [self updateStatus]; }
- (signed char)isBannerView { return _isBannerView; }
- (void)setIsBannerView:(signed char)value { _isBannerView = value != 0; [self updateButtonVisibilityState]; }
- (signed char)isRemoteDisc { return _isRemoteDisc; }
- (void)setRemoteDisc:(signed char)value { _isRemoteDisc = value != 0; [self updateStatus]; }
- (signed char)isUsingDisc { return _isUsingDisc; }
- (void)setUsingDisc:(signed char)value { _isUsingDisc = value != 0; [self updateStatus]; }
- (signed char)isWaitingForDisc { return _isWaitingForDisc; }
- (void)setWaitingForDisc:(signed char)value { _isWaitingForDisc = value != 0; [self updateStatus]; }
- (NSButton *)connectAsButton { return _connectAsButton; }
- (NSButton *)shareScreenButton { return _shareScreenButton; }
- (NSStackView *)controlsStack { return controlsStack; }
- (void)setControlsStack:(NSStackView *)stack { controlsStack = stack; [self updateButtonVisibilityState]; }
- (void)updateStatus
{
    NSString *text = _statusText;
    if (text == nil || text.length == 0) {
        if (_isWaitingForDisc) text = @"Waiting for disc";
        else if (_isUsingDisc) text = @"Using shared disc";
        else if (_isRemoteDisc) text = @"Shared disc";
        else if (_userName.length != 0) text = [NSString stringWithFormat:@"Connected as %@", _userName];
        else text = @"";
    }
    if (_connectingTextField != nil) _connectingTextField.stringValue = text;
}
- (void)updateButtonVisibilityState
{
    BOOL visible = !_isBannerView;
    _connectAsButton.hidden = !visible;
    _shareScreenButton.hidden = !visible;
}
- (void)updateConnectAsButtonForConnectionState:(int)state
{
    if (_connectAsButton == nil) return;
    _connectAsButton.enabled = state == 0;
    _connectAsButton.title = state == 0 ? @"Connect As…" : @"Connected";
}
- (void)updateStatusTextForConnectionState:(int)state userName:(id)name
{
    self.connectionState = state;
    self.userName = [name isKindOfClass:[NSString class]] ? name : nil;
    [self updateStatus];
}
- (void)awakeFromNib { [self updateButtonVisibilityState]; [self updateStatus]; }
- (void)_frameChangedOnText:(id)text { (void)text; [self updateStatus]; }
@end
