// SPDX-License-Identifier: MIT
#import <AppKit/NSQuickActionValidator.h>
#import <Foundation/NSMutableSet.h>
#import <Foundation/NSSet.h>

@implementation _NSQuickActionValidator
+ (instancetype)validatorWithObserver:(id)observer {
    return [[self alloc] initWithObserver:observer];
}
- (instancetype)init { return [self initWithObserver:nil]; }
- (instancetype)initWithObserver:(id)observer {
    self = [super init];
    if (self) {
        _observer = observer;
        _activeValidations = [[NSMutableSet alloc] init];
        _validQuickActions = [[NSMutableSet alloc] init];
        _unvalidatedQuickActions = [[NSSet alloc] init];
    }
    return self;
}
- (id)itemSource { return _itemSource; }
- (void)setItemSource:(id)itemSource { _itemSource = itemSource; }
- (NSSet *)unvalidatedQuickActions { return _unvalidatedQuickActions; }
- (void)setUnvalidatedQuickActions:(NSSet *)actions {
    _unvalidatedQuickActions = [actions copy] ?: [[NSSet alloc] init];
    [_validQuickActions removeAllObjects];
}
- (NSSet *)validQuickActions { return [_validQuickActions copy]; }
// TODO: Run action validation against itemSource on the autovalidation scheduler.
- (void)scheduleAutovalidation { [_validQuickActions removeAllObjects]; }
- (void)cancel {
    [_activeValidations removeAllObjects];
    [_validQuickActions removeAllObjects];
    _itemSource = nil;
}
@end
