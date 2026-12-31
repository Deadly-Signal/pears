// SPDX-License-Identifier: MIT
#import <AppKit/NSToolbarExtras.h>
#import <objc/runtime.h>

static char PearsBadgeStringKey;
static char PearsBadgeImageKey;
static char PearsBadgeAccessibilityKey;

@implementation NSToolbarItemBadge
+ (instancetype)badgeWithCount:(NSUInteger)count {
    return [self badgeWithString:[NSString stringWithFormat:@"%lu", (unsigned long)count]];
}
+ (instancetype)badgeWithString:(NSString *)string { return [[self alloc] initWithString:string]; }
+ (instancetype)indicator { return [[self alloc] initWithString:@""]; }
- (instancetype)initWithString:(NSString *)string {
    self = [super init];
    if (self) self.string = string;
    return self;
}
- (NSString *)string { return objc_getAssociatedObject(self, &PearsBadgeStringKey); }
- (void)setString:(NSString *)value
{
    objc_setAssociatedObject(self, &PearsBadgeStringKey, [value copy],
                             OBJC_ASSOCIATION_COPY_NONATOMIC);
}
- (NSImage *)image { return objc_getAssociatedObject(self, &PearsBadgeImageKey); }
- (void)setImage:(NSImage *)value { objc_setAssociatedObject(self, &PearsBadgeImageKey, value, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (NSString *)accessibilityDescription { return objc_getAssociatedObject(self, &PearsBadgeAccessibilityKey) ?: self.string; }
- (void)setAccessibilityDescription:(NSString *)value
{
    objc_setAssociatedObject(self, &PearsBadgeAccessibilityKey, [value copy],
                             OBJC_ASSOCIATION_COPY_NONATOMIC);
}
@end
