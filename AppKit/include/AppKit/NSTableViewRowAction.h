// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSString.h>

@class NSColor, NSImage, NSMenu;
@class NSTableViewRowAction;

typedef long long NSTableViewRowActionStyle;
enum {
    NSTableViewRowActionStyleRegular = 0,
    NSTableViewRowActionStyleDestructive = 1
};

typedef void (^NSTableViewRowActionHandler)(NSTableViewRowAction *action,
                                             NSInteger row);

@interface NSTableViewRowAction : NSObject <NSCopying> {
@private
    long long _style;
    NSString *_title;
    id _handler;
    NSColor *_backgroundColor;
    NSImage *_image;
    NSMenu *_menu;
    signed char _allowsFullSwipe;
}
+ (instancetype)rowActionWithStyle:(NSTableViewRowActionStyle)style
                              title:(NSString *)title
                            handler:(NSTableViewRowActionHandler)handler;
+ (instancetype)rowActionWithStyle:(NSTableViewRowActionStyle)style
                              title:(NSString *)title
                    allowsFullSwipe:(BOOL)allowsFullSwipe
                            handler:(NSTableViewRowActionHandler)handler;
+ (instancetype)rowActionWithTitle:(NSString *)title menu:(NSMenu *)menu;
@property (nonatomic) NSTableViewRowActionStyle style;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSColor *backgroundColor;
@property (nonatomic, retain) NSImage *image;
@property (nonatomic, retain) NSMenu *menu;
@property (nonatomic) BOOL allowsFullSwipe;
@property (nonatomic, readonly, getter=_handler) NSTableViewRowActionHandler handler;
@end
