// SPDX-License-Identifier: MIT
#import <AppKit/NSImageSymbolConfiguration.h>
#import <math.h>

int main(void)
{
    NSImageSymbolConfiguration *base =
        [NSImageSymbolConfiguration configurationWithPointSize:18.0 weight:0.25 scale:2];
    NSImageSymbolConfiguration *same =
        [NSImageSymbolConfiguration configurationWithPointSize:18.0 weight:0.25 scale:2];
    if (base.pointSize != 18.0 || base.weight != 0.25 || base.scale != 2 ||
        ![base isEqual:same] || base.hash != same.hash)
        return 1;

    NSImageSymbolConfiguration *invalid =
        [NSImageSymbolConfiguration configurationWithPointSize:-INFINITY
            weight:NAN scale:99];
    if (invalid.pointSize != 0.0 || invalid.weight != 0.0 || invalid.scale != 0)
        return 2;
    if (![[base configurationByApplyingConfiguration:nil] isEqual:base])
        return 3;
    return 0;
}
