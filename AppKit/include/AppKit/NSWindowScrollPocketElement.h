// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSView.h>

@class NSWindow;
@class NSViewCornerRadii;

@interface NSWindowScrollPocketElement : NSObject {
@private
    void *_identifier;
    NSWindow *_window;
    long long _style;
    NSViewCornerRadii *_cornerRadii;
    NSRect _frame;
}
- (instancetype)initWithWindow:(NSWindow *)window frame:(NSRect)frame style:(long long)style cornerRadii:(NSViewCornerRadii *)radii;
@property (nonatomic) void *identifier;
@property (nonatomic, retain) NSWindow *window;
@property (nonatomic) NSRect frame;
@property (nonatomic) long long style;
@property (nonatomic, retain) NSViewCornerRadii *cornerRadii;
@end
