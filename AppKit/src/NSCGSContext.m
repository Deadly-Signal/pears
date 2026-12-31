// SPDX-License-Identifier: MIT
#import <AppKit/NSCGSContext.h>
@implementation NSCGSContext
+ (id)graphicsContextWithAttributes:(NSDictionary *)attributes { (void)attributes; return [[self alloc] init]; }
- (void)_invalidate {}
- (void)flushGraphics {}
- (void *)graphicsPort { return NULL; }
- (unsigned int)windowID { return 0; }
@end
