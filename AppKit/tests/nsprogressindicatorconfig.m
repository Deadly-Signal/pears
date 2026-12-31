// SPDX-License-Identifier: MIT
#import <AppKit/NSProgressIndicatorConfiguration.h>
#include <assert.h>

int main(void)
{
    NSProgressIndicatorConfiguration *configuration =
        [[NSProgressIndicatorConfiguration alloc] init];
    assert(configuration != nil);
    configuration.minValue = 10.0;
    configuration.maxValue = 30.0;
    configuration.value = 15.0;
    assert(configuration.progress == 0.25);
    assert(configuration.value == 15.0);
    configuration.indeterminate = YES;
    configuration.usesThreadedAnimation = YES;
    assert(configuration.isIndeterminate && configuration.usesThreadedAnimation);
    NSProgressIndicatorConfiguration *copy = [configuration copy];
    assert(copy.progress == configuration.progress);
    assert(copy.maxValue == configuration.maxValue);
    return 0;
}
