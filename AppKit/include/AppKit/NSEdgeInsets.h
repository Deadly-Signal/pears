// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSGeometry.h>

typedef struct NSEdgeInsets {
    double top;
    double left;
    double bottom;
    double right;
} NSEdgeInsets;

static const NSEdgeInsets NSEdgeInsetsZero = { 0.0, 0.0, 0.0, 0.0 };

static inline NSEdgeInsets
NSEdgeInsetsMake(double top, double left, double bottom, double right)
{
    return (NSEdgeInsets){ top, left, bottom, right };
}
