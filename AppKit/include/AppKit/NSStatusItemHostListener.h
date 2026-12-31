// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
@class NSString;
@interface NSStatusItemHostListener : NSObject {
@private
    id _service;
    NSString *_serviceIdentifier;
    id _delegate;
}
@property (nonatomic, readonly) NSString *localServiceIdentifier;
- (id)initWithLocalServiceIdentifier:(NSString *)identifier;
- (void)activateWithDelegate:(id)delegate;
- (void)invalidate;
@end
