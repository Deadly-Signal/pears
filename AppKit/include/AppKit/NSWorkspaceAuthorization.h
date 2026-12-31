// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>

struct AuthorizationOpaqueRef;

@interface NSWorkspaceAuthorization : NSObject {
@private
    id _private;
}
- (instancetype)initWithAuthorizationRef:(struct AuthorizationOpaqueRef *)ref
                                  ofType:(long long)type;
- (id)data;
@end
