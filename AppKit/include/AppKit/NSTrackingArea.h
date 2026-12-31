// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSGeometry.h>
#import <Foundation/NSCoder.h>

@class NSDictionary<KeyType, ObjectType>;
@class NSCursor;

typedef NS_OPTIONS(NSUInteger, NSTrackingAreaOptions) {
    NSTrackingMouseEnteredAndExited = 0x01,
    NSTrackingMouseMoved = 0x02,
    NSTrackingCursorUpdate = 0x04,
    NSTrackingActiveWhenFirstResponder = 0x10,
    NSTrackingActiveInKeyWindow = 0x20,
    NSTrackingActiveInActiveApp = 0x40,
    NSTrackingActiveAlways = 0x80,
    NSTrackingAssumeInside = 0x100,
    NSTrackingInVisibleRect = 0x200,
    NSTrackingEnabledDuringMouseDrag = 0x400
};

@interface NSTrackingArea : NSObject <NSCopying, NSCoding> {
@private
    NSRect _rect;
    __weak id _owner;
    NSDictionary *_userInfo;
    NSUInteger _options;
    struct {
        unsigned int _installPending:1;
        unsigned int _uninstallPending:1;
        unsigned int _installed:1;
        unsigned int _enabled:1;
        unsigned int _removed:1;
        unsigned int _inside:1;
        unsigned int _mouseEnteredSent:1;
        unsigned int _suppressFirstMouseEntered:1;
        unsigned int _needsPressureConfigPushedToCG:1;
        unsigned int _pressureConfigPushedToCG:1;
        unsigned int _suppressPressureConfiguration:1;
        unsigned int _representsGestureRecognizers:1;
        unsigned int _reservedFlags:20;
    } _privateFlags;
    id _reserved;
}
- (instancetype)initWithRect:(NSRect)rect options:(NSTrackingAreaOptions)options
                       owner:(id)owner userInfo:(NSDictionary *)userInfo;
@property (nonatomic, readonly) NSCursor *cursor;
@property (nonatomic, readonly) NSRect rect;
@property (nonatomic, readonly) NSTrackingAreaOptions options;
@property (nonatomic, readonly, weak) id owner;
@property (nonatomic, readonly, copy) NSDictionary *userInfo;
@end
