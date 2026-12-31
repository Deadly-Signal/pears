// SPDX-License-Identifier: MIT
#import <AppKit/NSGlobalPreferenceTransition.h>
#import <Foundation/NSString.h>
#import <Foundation/NSNotification.h>

@implementation NSGlobalPreferenceTransition
// TODO: Match coordinator ordering and payloads after transition notification
// identifiers and schema are available from the system service.
+ (instancetype)transition { return [[self alloc] initTransition]; }
+ (instancetype)localTransition { return (NSGlobalPreferenceTransition *)[NSLocalGlobalPreferenceTransition localTransition]; }
- (instancetype)initTransition { return [super init]; }
- (void)postChangeNotification:(unsigned long long)notification completionHandler:(void (^)(void))handler
{
    void (^completion)(void) = [handler copy];
    _completionBlock = completion;
    @try {
        [[NSNotificationCenter defaultCenter] postNotificationName:
            [NSString stringWithFormat:@"%llu", notification] object:self];
    } @finally {
        // Completion must release transition clients even if an observer raises.
        if (_completionBlock == completion)
            _completionBlock = nil;
        if (completion != nil)
            completion();
    }
}
@end
