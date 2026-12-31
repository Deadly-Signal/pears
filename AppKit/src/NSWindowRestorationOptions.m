// SPDX-License-Identifier: MIT
#import <AppKit/NSWindowRestorationOptions.h>

@implementation NSWindowRestorationOptions
- (instancetype)init
{
    self = [super init];
    if (self != nil)
        restoreToActiveSpacesOnly = 0;
    return self;
}
- (signed char)restoreToActiveSpacesOnly { return restoreToActiveSpacesOnly; }
- (void)setRestoreToActiveSpacesOnly:(signed char)value { restoreToActiveSpacesOnly = value; }
- (signed char)_launchRestoration { return _launchRestoration; }
- (signed char)_isLaunchRestoration { return _launchRestoration; }
- (void)set_launchRestoration:(signed char)value { _launchRestoration = value; }
- (id)_restorerDelegate { return _restorerDelegateStorage; }
- (void)set_restorerDelegate:(id)value { _restorerDelegateStorage = value; }
- (void)set_restoreToActiveSpacesOnly:(signed char)value { restoreToActiveSpacesOnly = value; }
- (id)copyWithZone:(NSZone *)zone
{
    NSWindowRestorationOptions *copy = [[[self class] allocWithZone:zone] init];
    copy->restoreToActiveSpacesOnly = restoreToActiveSpacesOnly;
    copy->_launchRestoration = _launchRestoration;
    copy->_restorerDelegateStorage = _restorerDelegateStorage;
    return copy;
}
@end
