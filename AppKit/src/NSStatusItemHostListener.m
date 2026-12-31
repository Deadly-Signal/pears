// SPDX-License-Identifier: MIT
#import <AppKit/NSStatusItemHostListener.h>
#import <Foundation/NSString.h>
@implementation NSStatusItemHostListener
- (id)init { return [self initWithLocalServiceIdentifier:@""]; }
- (id)initWithLocalServiceIdentifier:(NSString *)identifier {
    if ((self = [super init])) _serviceIdentifier = [identifier copy];
    return self;
}
- (NSString *)localServiceIdentifier { return _serviceIdentifier; }
- (void)activateWithDelegate:(id)delegate { _delegate = delegate; }
- (void)invalidate { _service = nil; _delegate = nil; }
- (void)dealloc { [self invalidate]; }
@end
