// SPDX-License-Identifier: MIT
#import <AppKit/NSSharingCollaborationModeRestriction.h>
#import <Foundation/NSCoder.h>
#import <Foundation/NSURL.h>

@implementation NSSharingCollaborationModeRestriction
+ (BOOL)supportsSecureCoding { return YES; }
- (instancetype)initWithDisabledMode:(long long)mode
{
    return [self initWithDisabledMode:mode alertTitle:nil alertMessage:nil];
}
- (instancetype)initWithDisabledMode:(long long)mode alertTitle:(NSString *)title alertMessage:(NSString *)message
{
    return [self initWithDisabledMode:mode alertTitle:title alertMessage:message
        alertDismissButtonTitle:nil alertRecoverySuggestionButtonTitle:nil
        alertRecoverySuggestionButtonLaunchURL:nil];
}
- (instancetype)initWithDisabledMode:(long long)mode alertTitle:(NSString *)title alertMessage:(NSString *)message alertDismissButtonTitle:(NSString *)dismissTitle
{
    return [self initWithDisabledMode:mode alertTitle:title alertMessage:message
        alertDismissButtonTitle:dismissTitle alertRecoverySuggestionButtonTitle:nil
        alertRecoverySuggestionButtonLaunchURL:nil];
}
- (instancetype)initWithDisabledMode:(long long)mode alertTitle:(NSString *)title alertMessage:(NSString *)message alertDismissButtonTitle:(NSString *)dismissTitle alertContinueToModeButtonTitle:(NSString *)continueTitle
{
    self = [self initWithDisabledMode:mode alertTitle:title alertMessage:message
        alertDismissButtonTitle:dismissTitle];
    if (self != nil && continueTitle != nil) {
        _allowContinueToMode = 1;
        _alertRecoverySuggestionButtonTitle = [continueTitle copy];
    }
    return self;
}
- (instancetype)initWithDisabledMode:(long long)mode alertTitle:(NSString *)title alertMessage:(NSString *)message alertDismissButtonTitle:(NSString *)dismissTitle alertRecoverySuggestionButtonTitle:(NSString *)recoveryTitle alertRecoverySuggestionButtonLaunchURL:(NSURL *)url
{
    self = [super init];
    if (self != nil) {
        _disabledMode = mode;
        _alertTitle = [title copy];
        _alertMessage = [message copy];
        _alertDismissButtonTitle = [dismissTitle copy];
        _alertRecoverySuggestionButtonTitle = [recoveryTitle copy];
        _alertRecoverySuggestionButtonLaunchURL = [url copy];
    }
    return self;
}
- (signed char)allowContinueToMode { return _allowContinueToMode; }
- (long long)disabledMode { return _disabledMode; }
- (NSString *)alertTitle { return _alertTitle; }
- (NSString *)alertMessage { return _alertMessage; }
- (NSString *)alertDismissButtonTitle { return _alertDismissButtonTitle; }
- (NSString *)alertRecoverySuggestionButtonTitle { return _alertRecoverySuggestionButtonTitle; }
- (NSURL *)alertRecoverySuggestionButtonLaunchURL { return _alertRecoverySuggestionButtonLaunchURL; }
- (id)copyWithZone:(NSZone *)zone
{
    (void)zone;
    NSSharingCollaborationModeRestriction *copy =
        [[self class] allocWithZone:zone];
    copy = [copy initWithDisabledMode:_disabledMode alertTitle:_alertTitle
        alertMessage:_alertMessage alertDismissButtonTitle:_alertDismissButtonTitle
        alertRecoverySuggestionButtonTitle:_alertRecoverySuggestionButtonTitle
        alertRecoverySuggestionButtonLaunchURL:_alertRecoverySuggestionButtonLaunchURL];
    if (copy != nil)
        copy->_allowContinueToMode = _allowContinueToMode;
    return copy;
}
- (void)encodeWithCoder:(NSCoder *)coder
{
    [coder encodeInt64:_disabledMode forKey:@"disabledMode"];
    [coder encodeObject:_alertTitle forKey:@"alertTitle"];
    [coder encodeObject:_alertMessage forKey:@"alertMessage"];
    [coder encodeObject:_alertDismissButtonTitle forKey:@"alertDismissButtonTitle"];
    [coder encodeObject:_alertRecoverySuggestionButtonTitle forKey:@"alertRecoverySuggestionButtonTitle"];
    [coder encodeObject:_alertRecoverySuggestionButtonLaunchURL forKey:@"alertRecoverySuggestionButtonLaunchURL"];
    [coder encodeBool:_allowContinueToMode forKey:@"allowContinueToMode"];
}
- (instancetype)initWithCoder:(NSCoder *)coder
{
    self = [self initWithDisabledMode:[coder decodeInt64ForKey:@"disabledMode"]
        alertTitle:[coder decodeObjectOfClass:[NSString class] forKey:@"alertTitle"]
        alertMessage:[coder decodeObjectOfClass:[NSString class] forKey:@"alertMessage"]
        alertDismissButtonTitle:[coder decodeObjectOfClass:[NSString class] forKey:@"alertDismissButtonTitle"]
        alertRecoverySuggestionButtonTitle:[coder decodeObjectOfClass:[NSString class] forKey:@"alertRecoverySuggestionButtonTitle"]
        alertRecoverySuggestionButtonLaunchURL:[coder decodeObjectOfClass:[NSURL class] forKey:@"alertRecoverySuggestionButtonLaunchURL"]];
    if (self != nil)
        _allowContinueToMode = [coder decodeBoolForKey:@"allowContinueToMode"];
    return self;
}
- (NSString *)description
{
    return [NSString stringWithFormat:@"<%@: disabledMode=%lld>", NSStringFromClass([self class]), _disabledMode];
}
@end
