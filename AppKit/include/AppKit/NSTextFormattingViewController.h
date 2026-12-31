// SPDX-License-Identifier: MIT
#import <AppKit/NSViewController.h>
@class _NSTextFormattingViewControllerConfiguration, _NSTextFormattingViewControllerFormattingDescriptor;
@protocol NSTextInputClient_Async;
@protocol _NSTextFormattingViewControllerDelegate;
@interface _NSTextFormattingViewController : NSViewController {
    _NSTextFormattingViewControllerFormattingDescriptor *__formattingDescriptor;
    __weak id __delegate;
    __weak id _syncClient;
    __weak id<NSTextInputClient_Async> _asyncClient;
    _NSTextFormattingViewControllerConfiguration *_configuration;
    id $__lazy_storage_$_textFormattingViewModel;
    id $__lazy_storage_$_textFormattingView;
}
@property (nonatomic, readonly) _NSTextFormattingViewControllerConfiguration *configuration;
@property (nonatomic, retain) _NSTextFormattingViewControllerFormattingDescriptor *formattingDescriptor;
@property (nonatomic, weak) id<_NSTextFormattingViewControllerDelegate> delegate;
@property (nonatomic, weak) id _syncClient;
@property (nonatomic, weak) id<NSTextInputClient_Async> _asyncClient;
- (instancetype)initWithConfiguration:(_NSTextFormattingViewControllerConfiguration *)configuration;
- (void)_updateConfiguration:(_NSTextFormattingViewControllerConfiguration *)configuration;
- (void)_updateWithCurrentClient;
@end
