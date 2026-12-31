// SPDX-License-Identifier: MIT
#import <AppKit/NSUserInterfaceCompressionOptions.h>

int main(void)
{
    NSUserInterfaceCompressionOptions *hideText =
        [NSUserInterfaceCompressionOptions hideTextOption];
    NSUserInterfaceCompressionOptions *hideImages =
        [NSUserInterfaceCompressionOptions hideImagesOption];
    NSUserInterfaceCompressionOptions *combined =
        [hideText optionsByAddingOptions:hideImages];
    if (combined.empty || ![combined containsOptions:hideText] ||
        ![combined intersectsOptions:hideImages])
        return 1;
    if (![[combined optionsByRemovingOptions:hideText] isEqual:hideImages])
        return 2;
    if (![NSUserInterfaceCompressionOptions new].empty)
        return 3;
    return 0;
}
