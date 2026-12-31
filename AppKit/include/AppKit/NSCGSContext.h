// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSGraphicsContext.h>
@interface NSCGSContext : NSGraphicsContext
+ (id)graphicsContextWithAttributes:(NSDictionary *)attributes;
- (void)_invalidate;
- (void)flushGraphics;
- (void *)graphicsPort;
- (unsigned int)windowID;
@end
