// SPDX-License-Identifier: MIT
#import <AppKit/NSTextSelectionRect.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSNull.h>
#import <Foundation/NSString.h>
#import <Foundation/NSValue.h>
#import <objc/runtime.h>

static char NSTextSelectionRectStateKey;

@implementation NSTextSelectionRect
- (instancetype)initWithRect:(NSRect)rect writingDirection:(long long)direction
                  isVertical:(BOOL)vertical transform:(NSAffineTransform *)transform
{
    self = [super init];
    if (self) objc_setAssociatedObject(self, &NSTextSelectionRectStateKey,
        @{@"rect": [NSValue valueWithRect:rect], @"direction": @(direction),
          @"vertical": @(vertical), @"transform": transform ?: (id)[NSNull null]},
        OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return self;
}
- (NSDictionary *)_state { return objc_getAssociatedObject(self, &NSTextSelectionRectStateKey); }
- (NSRect)rect { return [[self _state][@"rect"] rectValue]; }
- (long long)writingDirection { return [[self _state][@"direction"] longLongValue]; }
- (BOOL)isVertical { return [[self _state][@"vertical"] boolValue]; }
- (NSAffineTransform *)transform { id value = [self _state][@"transform"]; return value == [NSNull null] ? nil : value; }
- (NSUInteger)hash { return [NSStringFromRect(self.rect) hash] ^ (NSUInteger)self.writingDirection ^ (self.isVertical ? 1U : 0U); }
- (BOOL)isEqual:(id)object
{
    if (object == self) return YES;
    if (![object isKindOfClass:[NSTextSelectionRect class]]) return NO;
    NSTextSelectionRect *other = object;
    return NSEqualRects(self.rect, other.rect) && self.writingDirection == other.writingDirection
        && self.isVertical == other.isVertical;
}
@end
