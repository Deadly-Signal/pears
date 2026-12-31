// SPDX-License-Identifier: MIT
#import <AppKit/NSWorkspaceAuthorization.h>
#import <Foundation/NSData.h>
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wavailability"
#import <Security/Authorization.h>
#pragma clang diagnostic pop

@interface _NSWorkspaceAuthorizationData : NSObject {
@public
    AuthorizationExternalForm _authExt;
    AuthorizationRef _auth;
    long long _type;
}
- (instancetype)initWithAuth:(AuthorizationRef)auth
              externalForm:(AuthorizationExternalForm)form type:(long long)type;
- (AuthorizationExternalForm)authExt;
- (AuthorizationRef)auth;
- (long long)type;
@end

@implementation _NSWorkspaceAuthorizationData
- (instancetype)initWithAuth:(AuthorizationRef)auth
              externalForm:(AuthorizationExternalForm)form type:(long long)type {
    self = [super init];
    if (self) {
        _auth = auth;
        _authExt = form;
        _type = type;
    }
    return self;
}
- (AuthorizationExternalForm)authExt { return _authExt; }
- (AuthorizationRef)auth { return _auth; }
- (long long)type { return _type; }
- (void)dealloc {
    if (_auth != NULL) AuthorizationFree(_auth, kAuthorizationFlagDefaults);
}
@end

@implementation NSWorkspaceAuthorization
- (instancetype)initWithAuthorizationRef:(struct AuthorizationOpaqueRef *)ref
                                  ofType:(long long)type {
    self = [super init];
    if (self) {
        AuthorizationExternalForm form = {0};
        AuthorizationRef ownedRef = NULL;
        if (ref != NULL
            && AuthorizationMakeExternalForm((AuthorizationRef)ref, &form)
                == errAuthorizationSuccess) {
            if (AuthorizationCreateFromExternalForm(&form, &ownedRef)
                != errAuthorizationSuccess) {
                ownedRef = NULL;
            }
        }
        _private = [[_NSWorkspaceAuthorizationData alloc]
            initWithAuth:ownedRef externalForm:form type:type];
    }
    return self;
}

- (id)data {
    _NSWorkspaceAuthorizationData *privateData = _private;
    if (privateData == nil) return nil;
    return [NSData dataWithBytes:&privateData->_authExt length:sizeof(privateData->_authExt)];
}
@end
