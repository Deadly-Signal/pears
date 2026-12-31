// SPDX-License-Identifier: MIT
#import <AppKit/NSLocalSavePanel.h>

@implementation NSLocalSavePanel
// Standalone use retains NSPanel behavior; the shared save-panel state and
// deterministic completion fallback are implemented by NSSavePanel.
@end
