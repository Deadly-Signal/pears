// SPDX-License-Identifier: MIT
#import <AppKit/NSTouchBarItemOverlayOptions.h>
#import <Foundation/NSString.h>
@implementation NSTouchBarItemOverlayOptions
+ (instancetype)standardOptions { return [[self alloc] initWithType:0 point:NULL edge:0]; }
+ (instancetype)overlayOptionsWithPoint:(NSPoint)point edge:(long long)edge { return [[self alloc] initWithType:1 point:&point edge:edge]; }
+ (instancetype)popoverOptionsWithPoint:(NSPoint)point edge:(long long)edge { return [[self alloc] initWithType:2 point:&point edge:edge]; }
- (instancetype)initWithType:(long long)type point:(const NSPoint *)point edge:(long long)edge {
    if ((self = [super init])) { _type = type; _point = point == NULL ? NSZeroPoint : *point; _edge = edge; }
    return self;
}
- (long long)type { return _type; }
- (const NSPoint *)point { return &_point; }
- (long long)edge { return _edge; }
- (id)copyWithZone:(NSZone *)zone { (void)zone; return self; }
- (NSString *)description { return [NSString stringWithFormat:@"<%@: type=%lld point=(%g,%g) edge=%lld>", NSStringFromClass([self class]), _type, _point.x, _point.y, _edge]; }
@end
