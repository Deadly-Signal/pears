// SPDX-License-Identifier: MIT
// Exercise NSSavePanel presentation, completion, cancellation, and reuse.
#import <AppKit/NSSavePanel.h>
#import <AppKit/NSOpenPanel.h>
#import <Foundation/NSURL.h>
#import <Foundation/NSError.h>

@interface PanelServiceWindow : NSObject
@property (nonatomic, copy) void (^sheetCompletion)(NSInteger);
@property BOOL ended;
@property NSInteger endCode;
@property BOOL keyWindow;
@property NSUInteger makeKeyCount;
- (void)beginSheet:(id)sheet completionHandler:(void (^)(NSInteger))handler;
- (void)endSheet:(id)sheet returnCode:(NSInteger)code;
- (BOOL)isKeyWindow;
- (void)makeKeyWindow;
@end

@implementation PanelServiceWindow
- (void)beginSheet:(id)sheet completionHandler:(void (^)(NSInteger))handler
{
    (void)sheet;
    self.sheetCompletion = handler;
}
- (void)endSheet:(id)sheet returnCode:(NSInteger)code
{
    (void)sheet;
    self.ended = YES;
    self.endCode = code;
}
- (BOOL)isKeyWindow { return self.keyWindow; }
- (void)makeKeyWindow
{
    self.keyWindow = YES;
    self.makeKeyCount++;
}
@end

@interface CallbackServicePanel : NSSavePanel
@property (nonatomic, copy) void (^serviceCompletion)(NSInteger);
- (void)beginServicePanelWithCompletionHandler:(void (^)(NSInteger))handler;
@end

@implementation CallbackServicePanel
- (void)beginServicePanelWithCompletionHandler:(void (^)(NSInteger))handler
{
    self.serviceCompletion = handler;
}
@end

@interface TestSavePanelProxy : NSObject
@property (nonatomic, copy) void (^serviceCompletion)(NSInteger, NSError *);
@property NSUInteger cancelCount;
- (void)beginServicePanelWithCompletionHandler:
    (void (^)(NSInteger, NSError *))handler;
- (void)cancelServicePanel;
@end

@implementation TestSavePanelProxy
- (void)beginServicePanelWithCompletionHandler:
    (void (^)(NSInteger, NSError *))handler
{
    self.serviceCompletion = handler;
}
- (void)cancelServicePanel { self.cancelCount++; }
@end

@interface ProxyBackedServicePanel : NSSavePanel
@property (nonatomic, strong) TestSavePanelProxy *serviceProxy;
@end

@implementation ProxyBackedServicePanel
@end

@interface ServiceErrorReceiver : NSObject
@property (nonatomic, strong) NSError *receivedError;
- (void)panel:(NSSavePanel *)panel didFailWithError:(NSError *)error;
@end

@implementation ServiceErrorReceiver
- (void)panel:(NSSavePanel *)panel didFailWithError:(NSError *)error
{
    (void)panel;
    self.receivedError = error;
}
@end

int main(void)
{
    NSSavePanel *panel = [NSSavePanel savePanel];
    PanelServiceWindow *window = [[PanelServiceWindow alloc] init];
    window.keyWindow = YES;
    __block NSInteger completionCount = 0;
    __block NSInteger completionCode = -1;
    [panel beginSheetModalForWindow:window completionHandler:^(NSInteger code) {
        completionCount++;
        completionCode = code;
    }];
    if (panel.runMode != 2 || window.sheetCompletion == nil ||
        panel.panelCompleted)
        return 1;
    panel.nameFieldStringValue = @"final.txt";
    [panel ok:nil];
    if (!panel.panelCompleted || !window.ended || window.endCode != 1 ||
        window.makeKeyCount != 1 || completionCount != 1 || completionCode != 1 ||
        ![panel.URL.lastPathComponent isEqualToString:@"final.txt"])
        return 2;
    [panel cancel:nil];
    if (completionCount != 1)
        return 3;

    window.ended = NO;
    window.keyWindow = NO;
    [panel beginSheetModalForWindow:window completionHandler:^(NSInteger code) {
        completionCount++;
        completionCode = code;
    }];
    [panel cancel:nil];
    if (!window.ended || window.endCode != 0 || window.makeKeyCount != 1 ||
        completionCount != 2 ||
        completionCode != 0 || panel.URL != nil)
        return 4;

    NSOpenPanel *open = [NSOpenPanel openPanel];
    open.finalURLs = @[[NSURL fileURLWithPath:@"/etc/hosts"],
                       [NSURL fileURLWithPath:@"/etc/passwd"]];
    open.allowsMultipleSelection = NO;
    if (open.URLs.count != 1 ||
        ![open.filenames.firstObject isEqualToString:@"hosts"])
        return 5;

    CallbackServicePanel *service = [[CallbackServicePanel alloc] init];
    __block NSInteger serviceResult = -1;
    [service beginSheetModalForWindow:nil
                    completionHandler:^(NSInteger code) {
                        serviceResult = code;
                    }];
    if (service.serviceCompletion == nil || service.panelCompleted ||
        service.runMode != 2)
        return 6;
    service.serviceCompletion(1);
    if (!service.panelCompleted || serviceResult != 1 || service.runMode != 0)
        return 7;

    ProxyBackedServicePanel *proxyPanel =
        [[ProxyBackedServicePanel alloc] init];
    proxyPanel.serviceProxy = [[TestSavePanelProxy alloc] init];
    __block NSInteger proxyResult = -1;
    [proxyPanel beginSheetModalForWindow:nil completionHandler:
        ^(NSInteger code) { proxyResult = code; }];
    NSError *serviceError = [NSError errorWithDomain:@"test" code:8
        userInfo:@{}];
    ServiceErrorReceiver *receiver = [[ServiceErrorReceiver alloc] init];
    proxyPanel.openSaveDelegate = (id<NSOpenSavePanelDelegate>)receiver;
    proxyPanel.serviceProxy.serviceCompletion(1, serviceError);
    if (!proxyPanel.panelCompleted || proxyResult != 0 ||
        proxyPanel.runMode != 0 || receiver.receivedError != serviceError)
        return 8;
    [proxyPanel beginSheetModalForWindow:nil completionHandler:nil];
    [proxyPanel cancel:nil];
    if (proxyPanel.serviceProxy.cancelCount != 1 ||
        !proxyPanel.panelCompleted)
        return 9;
    return 0;
}
