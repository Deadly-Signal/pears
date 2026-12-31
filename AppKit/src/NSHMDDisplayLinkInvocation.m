// SPDX-License-Identifier: MIT
#import <AppKit/NSHMDDisplayLink.h>
#import <objc/runtime.h>

static char PearsHMDTimestampKey;
static char PearsHMDDurationKey;

@implementation NSHMDDisplayLinkInvocation
- (double)timestamp { return [objc_getAssociatedObject(self, &PearsHMDTimestampKey) doubleValue]; }
- (double)duration { return [objc_getAssociatedObject(self, &PearsHMDDurationKey) doubleValue]; }
@end
