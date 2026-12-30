// SPDX-License-Identifier: MIT
// Focused geometry checks for corner-radius resolution and normalization.
#import <AppKit/NSViewCornerConfiguration.h>
#import <float.h>
#import <math.h>

int main(void)
{
    _NSCornerRadius *fixed = [_NSCornerRadius fixedRadius:18.0];
    NSViewCornerConfiguration *configuration =
        [NSViewCornerConfiguration configurationWithRadius:fixed];
    NSViewCornerRadii *container =
        [[NSViewCornerRadii alloc] initWithTopLeft:30.0 topRight:20.0
                                        bottomLeft:12.0 bottomRight:10.0];
    NSViewCornerRadii *resolved =
        [configuration _resolvedCornerRadiiForSubviewRect:NSMakeRect(10, 10, 80, 40)
                                             containerRect:NSMakeRect(0, 0, 100, 60)
                                     containerCornerRadii:container
                                                isFlipped:NO];
    if (resolved.topLeft != 18.0 || resolved.topRight != 18.0 ||
        resolved.bottomLeft != 18.0 || resolved.bottomRight != 18.0)
        return 1;

    NSViewCornerConfiguration *verticalPairs =
        [NSViewCornerConfiguration configurationWithTopLeftRadius:
            [_NSCornerRadius fixedRadius:4.0]
                                            topRightRadius:
            [_NSCornerRadius fixedRadius:9.0]
                                          bottomLeftRadius:
            [_NSCornerRadius fixedRadius:4.0]
                                         bottomRightRadius:
            [_NSCornerRadius fixedRadius:9.0]];
    resolved = [verticalPairs _resolvedCornerRadiiForSubviewRect:
        NSMakeRect(0, 0, 100, 60)
                                              containerRect:NSMakeRect(0, 0, 100, 60)
                                      containerCornerRadii:container
                                                 isFlipped:NO];
    if (resolved.topLeft != 4.0 || resolved.topRight != 9.0 ||
        resolved.bottomLeft != 4.0 || resolved.bottomRight != 9.0)
        return 9;

    NSViewCornerConfiguration *horizontalPairs =
        [NSViewCornerConfiguration configurationWithTopLeftRadius:
            [_NSCornerRadius fixedRadius:4.0]
                                            topRightRadius:
            [_NSCornerRadius fixedRadius:4.0]
                                          bottomLeftRadius:
            [_NSCornerRadius fixedRadius:9.0]
                                         bottomRightRadius:
            [_NSCornerRadius fixedRadius:9.0]];
    resolved = [horizontalPairs _resolvedCornerRadiiForSubviewRect:
        NSMakeRect(0, 0, 100, 60)
                                              containerRect:NSMakeRect(0, 0, 100, 60)
                                      containerCornerRadii:container
                                                 isFlipped:NO];
    if (resolved.topLeft != 4.0 || resolved.topRight != 4.0 ||
        resolved.bottomLeft != 9.0 || resolved.bottomRight != 9.0)
        return 10;

    NSViewCornerConfiguration *concentric =
        [NSViewCornerConfiguration configurationWithRadius:
            [_NSCornerRadius containerConcentricRadius]];
    resolved = [concentric _resolvedCornerRadiiForSubviewRect:NSMakeRect(10, 10, 80, 40)
                                                containerRect:NSMakeRect(0, 0, 100, 60)
                                        containerCornerRadii:container
                                                   isFlipped:NO];
    if (resolved.topLeft != 20.0 || resolved.topRight != 10.0 ||
        resolved.bottomLeft != 2.0 || resolved.bottomRight != 0.0)
        return 2;
    concentric = [NSViewCornerConfiguration configurationWithRadius:
        [_NSCornerRadius containerConcentricRadiusWithMinimum:5.0]];
    resolved = [concentric _resolvedCornerRadiiForSubviewRect:
        NSMakeRect(10, 10, 80, 40) containerRect:NSMakeRect(0, 0, 100, 60)
        containerCornerRadii:container isFlipped:YES];
    if (resolved.topLeft != 20.0 || resolved.topRight != 10.0 ||
        resolved.bottomLeft != 5.0 || resolved.bottomRight != 5.0)
        return 11;
    // In a flipped container, the same numeric y offset is the top inset,
    // not the bottom inset; this swaps which container radius is inherited.
    concentric = [NSViewCornerConfiguration configurationWithRadius:
        [_NSCornerRadius containerConcentricRadius]];
    resolved = [concentric _resolvedCornerRadiiForSubviewRect:
        NSMakeRect(10, 5, 80, 40) containerRect:NSMakeRect(0, 0, 100, 60)
        containerCornerRadii:container isFlipped:YES];
    if (resolved.topLeft != 25.0 || resolved.topRight != 15.0 ||
        resolved.bottomLeft != 0.0 || resolved.bottomRight != 0.0)
        return 12;

    NSViewCornerRadii *clamped =
        [[NSViewCornerRadii alloc] initWithTopLeft:-1.0 topRight:INFINITY
                                        bottomLeft:4.0 bottomRight:8.0];
    if (clamped.topLeft != 0.0 || clamped.topRight != 0.0)
        return 3;

    NSViewCornerConfiguration *capsule =
        [NSViewCornerConfiguration capsuleCornerConfiguration];
    resolved = [capsule _resolvedCornerRadiiForSubviewRect:NSMakeRect(0, 0, 90, 24)
                                             containerRect:NSMakeRect(0, 0, 90, 24)
                                     containerCornerRadii:container
                                                isFlipped:NO];
    if (resolved.topLeft != 12.0 || resolved.topRight != 12.0 ||
        resolved.bottomLeft != 12.0 || resolved.bottomRight != 12.0)
        return 4;
    if (![capsule _isDependentOnOwnGeometry])
        return 5;

    capsule = [NSViewCornerConfiguration capsuleCornerConfigurationWithMaximumRadius:7.0];
    resolved = [capsule _resolvedCornerRadiiForSubviewRect:NSMakeRect(0, 0, 90, 24)
                                             containerRect:NSMakeRect(0, 0, 90, 24)
                                     containerCornerRadii:container
                                                isFlipped:NO];
    if (resolved.topLeft != 7.0 || resolved.topRight != 7.0 ||
        resolved.bottomLeft != 7.0 || resolved.bottomRight != 7.0)
        return 6;

    resolved = [capsule _resolvedCornerRadiiForSubviewRect:
        NSMakeRect(0, 0, INFINITY, 24)
                                             containerRect:NSMakeRect(0, 0, 90, 24)
                                     containerCornerRadii:container
                                                isFlipped:NO];
    if (resolved.topLeft != 0.0 || resolved.topRight != 0.0 ||
        resolved.bottomLeft != 0.0 || resolved.bottomRight != 0.0)
        return 7;

    NSViewCornerConfiguration *largeFixed =
        [NSViewCornerConfiguration configurationWithRadius:
            [_NSCornerRadius fixedRadius:DBL_MAX]];
    resolved = [largeFixed _resolvedCornerRadiiForSubviewRect:
        NSMakeRect(0, 0, DBL_MAX, DBL_MAX)
                                             containerRect:NSMakeRect(0, 0, 1, 1)
                                     containerCornerRadii:container
                                                isFlipped:NO];
    if (!isfinite(resolved.topLeft) || resolved.topLeft < 0.0 ||
        resolved.topLeft > DBL_MAX)
        return 8;
    return 0;
}
