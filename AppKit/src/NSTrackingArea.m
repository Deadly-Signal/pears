// SPDX-License-Identifier: MIT
#import <AppKit/NSTrackingArea.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>
#include <math.h>

static char PearsTrackingAreaEnabledKey;

@implementation NSTrackingArea

- (instancetype)initWithRect:(NSRect)rect options:(NSTrackingAreaOptions)options
                       owner:(id)owner userInfo:(NSDictionary *)userInfo
{
    self = [super init];
    if (self != nil) {
        if (!isfinite(rect.origin.x) || !isfinite(rect.origin.y) ||
            !isfinite(rect.size.width) || !isfinite(rect.size.height) ||
            rect.size.width < 0.0 || rect.size.height < 0.0) {
            return nil;
        }
        _rect = rect;
        _options = options;
        _owner = owner;
        _userInfo = [userInfo copy];
        _privateFlags._enabled = 1;
    }
    return self;
}

- (NSRect)rect { return _rect; }
- (NSTrackingAreaOptions)options { return _options; }
- (id)owner { return _owner; }
- (NSDictionary *)userInfo { return _userInfo; }
- (NSCursor *)cursor
{
    // Cursor ownership is managed by the view/window tracking backend.
    return nil;
}

- (BOOL)isEnabled
{
    NSNumber *override = objc_getAssociatedObject(self, &PearsTrackingAreaEnabledKey);
    return override == nil ? _privateFlags._enabled != 0 : override.boolValue;
}

- (BOOL)pearsIsInside { return _privateFlags._inside != 0; }
- (void)pearsSetInside:(BOOL)inside { _privateFlags._inside = inside != NO; }

- (void)setEnabled:(BOOL)enabled
{
    _privateFlags._enabled = enabled != NO;
    _privateFlags._inside = 0;
    _privateFlags._mouseEnteredSent = 0;
    objc_setAssociatedObject(self, &PearsTrackingAreaEnabledKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (id)copyWithZone:(NSZone *)zone
{
    (void)zone;
    return [[NSTrackingArea alloc] initWithRect:_rect options:_options
        owner:_owner userInfo:_userInfo];
}

- (void)encodeWithCoder:(NSCoder *)coder
{
    [coder encodeRect:_rect forKey:@"NSTrackingAreaRect"];
    [coder encodeInteger:(NSInteger)_options forKey:@"NSTrackingAreaOptions"];
    [coder encodeObject:_owner forKey:@"NSTrackingAreaOwner"];
    [coder encodeObject:_userInfo forKey:@"NSTrackingAreaUserInfo"];
}

- (instancetype)initWithCoder:(NSCoder *)coder
{
    return [self initWithRect:[coder decodeRectForKey:@"NSTrackingAreaRect"]
        options:(NSTrackingAreaOptions)[coder decodeIntegerForKey:@"NSTrackingAreaOptions"]
        owner:[coder decodeObjectForKey:@"NSTrackingAreaOwner"]
        userInfo:[coder decodeObjectForKey:@"NSTrackingAreaUserInfo"]];
}

@end
