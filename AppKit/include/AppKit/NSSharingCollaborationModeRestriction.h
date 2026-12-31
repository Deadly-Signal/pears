// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSString.h>

@class NSURL, NSCoder;

@interface NSSharingCollaborationModeRestriction : NSObject <NSCopying, NSSecureCoding> {
@private
    signed char _allowContinueToMode;
    long long _disabledMode;
    NSString *_alertTitle;
    NSString *_alertMessage;
    NSString *_alertDismissButtonTitle;
    NSString *_alertRecoverySuggestionButtonTitle;
    NSURL *_alertRecoverySuggestionButtonLaunchURL;
}
+ (BOOL)supportsSecureCoding;
- (instancetype)initWithDisabledMode:(long long)mode;
- (instancetype)initWithDisabledMode:(long long)mode alertTitle:(NSString *)title alertMessage:(NSString *)message;
- (instancetype)initWithDisabledMode:(long long)mode alertTitle:(NSString *)title alertMessage:(NSString *)message alertDismissButtonTitle:(NSString *)dismissTitle;
- (instancetype)initWithDisabledMode:(long long)mode alertTitle:(NSString *)title alertMessage:(NSString *)message alertDismissButtonTitle:(NSString *)dismissTitle alertContinueToModeButtonTitle:(NSString *)continueTitle;
- (instancetype)initWithDisabledMode:(long long)mode alertTitle:(NSString *)title alertMessage:(NSString *)message alertDismissButtonTitle:(NSString *)dismissTitle alertRecoverySuggestionButtonTitle:(NSString *)recoveryTitle alertRecoverySuggestionButtonLaunchURL:(NSURL *)url;
@property (nonatomic, readonly) signed char allowContinueToMode;
@property (nonatomic, readonly) long long disabledMode;
@property (nonatomic, readonly, copy) NSString *alertTitle;
@property (nonatomic, readonly, copy) NSString *alertMessage;
@property (nonatomic, readonly, copy) NSString *alertDismissButtonTitle;
@property (nonatomic, readonly, copy) NSString *alertRecoverySuggestionButtonTitle;
@property (nonatomic, readonly, copy) NSURL *alertRecoverySuggestionButtonLaunchURL;
@end
