// SPDX-License-Identifier: MIT
#import <AppKit/NSWorkspaceOpenConfiguration.h>
#import <assert.h>

int main(void)
{
    NSWorkspaceOpenConfiguration *configuration =
        [NSWorkspaceOpenConfiguration configuration];
    assert(configuration.promptsUserIfNeeded);
    assert(configuration.addsToRecentItems);
    assert(configuration.activates);
    assert(configuration.allowsRunningApplicationSubstitution);

    configuration.promptsUserIfNeeded = 0;
    configuration.addsToRecentItems = 0;
    configuration.activates = 0;
    configuration.hides = 1;
    configuration.hidesOthers = 1;
    configuration.forPrinting = 1;
    configuration.createsNewApplicationInstance = 1;
    configuration.allowsRunningApplicationSubstitution = 0;
    configuration.requiresUniversalLinks = 1;
    configuration.architecture = 7;
    configuration.arguments = @[ @"--example" ];
    configuration.environment = @{ @"PEARS_TEST": @"yes" };

    NSWorkspaceOpenConfiguration *copy = [configuration copy];
    assert([copy isEqual:configuration]);
    assert(copy.hash == configuration.hash);
    assert(copy.architecture == 7);
    assert(copy.isForPrinting && copy.hides && copy.hidesOthers);
    assert(copy.createsNewApplicationInstance && copy.requiresUniversalLinks);
    assert([copy.arguments isEqual:@[ @"--example" ]]);
    assert([copy.environment isEqual:@{ @"PEARS_TEST": @"yes" }]);

    copy.architecture = 1;
    assert(![copy isEqual:configuration]);
    assert(configuration.architecture == 7);
    return 0;
}
