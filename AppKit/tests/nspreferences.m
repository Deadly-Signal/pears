// SPDX-License-Identifier: MIT
#import <AppKit/NSPreferences.h>

int main(void)
{
    NSPreferencesModule *module = [NSPreferencesModule sharedInstance];
    [module didChange];
    if (!module.hasChangesPending)
        return 1;
    [module saveChanges];
    if (module.hasChangesPending)
        return 2;
    NSPreferences *preferences = [[NSPreferences alloc] init];
    [preferences addPreferenceNamed:@"General" owner:module];
    [preferences apply:nil];
    return [NSPreferences sharedPreferences] == nil ? 3 : 0;
}
