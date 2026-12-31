// SPDX-License-Identifier: MIT
#import <AppKit/NSToolbarExtras.h>

@implementation NSToolbarSpaceItem
+ (NSString *)itemIdentifier { return @"NSToolbarSpaceItem"; }
- (instancetype)init { return [self initWithItemIdentifier:[[self class] itemIdentifier]]; }
- (instancetype)initWithItemIdentifier:(NSString *)identifier {
    self = [super initWithItemIdentifier:identifier];
    if (self) { self.minSize = NSMakeSize(24.0, 0.0); self.maxSize = self.minSize; }
    return self;
}
- (BOOL)isSpace { return YES; }
- (NSSize)minSize { return [super minSize]; }
- (NSSize)maxSize { return [super maxSize]; }
- (NSView *)view { return nil; }
@end
