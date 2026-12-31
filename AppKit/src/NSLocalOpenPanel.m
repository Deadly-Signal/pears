// SPDX-License-Identifier: MIT
#import <AppKit/NSLocalOpenPanel.h>

@implementation NSLocalOpenPanel
// Standalone use inherits the generic panel lifecycle. Selection is supplied by
// callers through NSSavePanel's validated URL properties until a local UI
// adapter is part of this target.
@end
