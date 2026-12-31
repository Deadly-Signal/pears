// SPDX-License-Identifier: MIT
#import <AppKit/NSTextFormattingViewController.h>
#import <AppKit/NSTextFormattingViewControllerConfiguration.h>
#import <AppKit/NSTextFormattingViewControllerFormattingDescriptor.h>

@implementation _NSTextFormattingViewController
- (instancetype)init { return [self initWithConfiguration:[[_NSTextFormattingViewControllerConfiguration alloc] init]]; }
- (instancetype)initWithConfiguration:(_NSTextFormattingViewControllerConfiguration *)configuration {
    if ((self = [super initWithNibName:nil bundle:nil])) {
        _configuration = configuration ?: [[_NSTextFormattingViewControllerConfiguration alloc] init];
        __formattingDescriptor = [[_NSTextFormattingViewControllerFormattingDescriptor alloc] init];
        self.preferredContentSize = NSMakeSize(320.0, 44.0);
    }
    return self;
}
- (instancetype)initWithNibName:(NSString *)name bundle:(NSBundle *)bundle {
    (void)name; (void)bundle;
    return [self init];
}
- (void)loadView { self.view = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 320, 44)]; }
- (_NSTextFormattingViewControllerConfiguration *)configuration { return _configuration; }
- (_NSTextFormattingViewControllerFormattingDescriptor *)formattingDescriptor { return __formattingDescriptor; }
- (void)setFormattingDescriptor:(_NSTextFormattingViewControllerFormattingDescriptor *)value {
    __formattingDescriptor = value ?: [[_NSTextFormattingViewControllerFormattingDescriptor alloc] init];
    [self _updateWithCurrentClient];
}
- (id)delegate { return __delegate; }
- (void)setDelegate:(id)value { __delegate = value; }
- (id)_syncClient { return _syncClient; }
- (void)set_syncClient:(id)value { _syncClient = value; [self _updateWithCurrentClient]; }
- (id)_asyncClient { return _asyncClient; }
- (void)set_asyncClient:(id)value { _asyncClient = value; [self _updateWithCurrentClient]; }
- (void)_updateConfiguration:(_NSTextFormattingViewControllerConfiguration *)value {
    _configuration = value ?: [[_NSTextFormattingViewControllerConfiguration alloc] init];
    [self _updateWithCurrentClient];
}
- (void)_updateWithCurrentClient {
    // TODO: Materialize the private component view model and route component-specific
    // selections through the delegate once the text-system bridge is implemented.
    id target = _syncClient ?: _asyncClient;
    SEL selector = @selector(_textFormattingViewController:didChangeFormattingDescriptor:);
    if (target && [target respondsToSelector:selector]) {
        void (*invoke)(id, SEL, id, id) = (void (*)(id, SEL, id, id))[target methodForSelector:selector];
        invoke(target, selector, self, __formattingDescriptor);
    }
}
- (void)viewWillAppear { [super viewWillAppear]; [self _updateWithCurrentClient]; }
@end
