// SPDX-License-Identifier: MIT
// Test-only class to force the linker to resolve Objective-C runtime symbols.
__attribute__((objc_root_class))
@interface PearsAppKitBuildProbe
+ (int)toolchainProbe;
@end

@implementation PearsAppKitBuildProbe
+ (int)toolchainProbe
{
    return 1;
}
@end
