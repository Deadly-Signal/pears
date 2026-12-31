// SPDX-License-Identifier: MIT
#import <AppKit/NSGlobalPreferenceTransition.h>

@implementation NSLocalGlobalPreferenceTransition
+ (instancetype)localTransition { return [[self alloc] initLocalTransition]; }
- (instancetype)initLocalTransition { return [super init]; }
- (void)_invalidate { _overlays = nil; _overlaySpaceID = 0; }
- (void)endTransitionWithoutPosting { [self _invalidate]; }
- (void)dealloc { [self _invalidate]; }
@end
