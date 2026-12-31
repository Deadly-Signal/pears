// SPDX-License-Identifier: MIT
#import <AppKit/NSQuickActionProvider.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSSet.h>

@implementation _NSQuickActionProvider
+ (instancetype)providerWithObserver:(id)observer presentationMode:(id)mode {
    return [[self alloc] initWithObserver:observer presentation:mode];
}
- (instancetype)init { return [self initWithObserver:nil presentation:nil]; }
- (instancetype)initWithObserver:(id)observer presentation:(id)presentation {
    self = [super init];
    if (self) { _observer = observer; _presentation = presentation; }
    return self;
}
// TODO: Merge and order actions from the three provider sources.
- (NSArray *)allOrderedQuickActions { return [NSArray array]; }
- (NSArray *)activeOrderedQuickActions { return [NSArray array]; }
- (NSSet *)allQuickActions { return [NSSet set]; }
- (NSSet *)activeQuickActions { return [NSSet set]; }
- (id)beginConfiguration { return nil; }
- (void)configurationDidChange:(id)change { (void)change; }
- (void)cancel {
    _isObservingSources = 0;
    _isObservingConfiguration = 0;
    _observer = nil;
}
@end
