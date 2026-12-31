// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSControl.h>

typedef NS_ENUM(NSInteger, NSPasteControlDisplayMode) {
    NSPasteControlDisplayModeDefault = 0,
    NSPasteControlDisplayModeIconOnly = 1,
    NSPasteControlDisplayModeLabelOnly = 2,
    NSPasteControlDisplayModeIconAndLabel = 3
};

@interface NSPasteControl : NSControl {
@private
    id _remoteView;
    id _remoteConnection;
    long long _displayMode;
}
- (instancetype)initWithFrame:(NSRect)frame;
- (instancetype)initWithDisplayMode:(NSPasteControlDisplayMode)displayMode;
@property NSPasteControlDisplayMode displayMode;
@end
