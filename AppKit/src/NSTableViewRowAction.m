// SPDX-License-Identifier: MIT
#import <AppKit/NSTableViewRowAction.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSImage.h>
#import <AppKit/NSMenu.h>
#import <Foundation/NSArray.h>

@implementation NSTableViewRowAction

+ (instancetype)rowActionWithStyle:(NSTableViewRowActionStyle)style
                              title:(NSString *)title
                            handler:(NSTableViewRowActionHandler)handler
{
    return [self rowActionWithStyle:style title:title allowsFullSwipe:YES
                            handler:handler];
}

+ (instancetype)rowActionWithStyle:(NSTableViewRowActionStyle)style
                              title:(NSString *)title
                    allowsFullSwipe:(BOOL)allowsFullSwipe
                            handler:(NSTableViewRowActionHandler)handler
{
    NSTableViewRowAction *action = [[self alloc] init];
    action.style = style;
    action.title = title;
    action.allowsFullSwipe = allowsFullSwipe;
    action->_handler = [handler copy];
    return action;
}

+ (instancetype)rowActionWithTitle:(NSString *)title menu:(NSMenu *)menu
{
    NSTableViewRowAction *action = [[self alloc] init];
    action.title = title;
    action.menu = menu;
    return action;
}

- (void)dealloc
{
    _handler = nil;
}

- (NSTableViewRowActionStyle)style { return _style; }
- (void)setStyle:(NSTableViewRowActionStyle)value { _style = value; }
- (NSString *)title { return _title; }
- (void)setTitle:(NSString *)value { _title = [value copy]; }
- (NSColor *)backgroundColor { return _backgroundColor; }
- (void)setBackgroundColor:(NSColor *)value { _backgroundColor = [value copy]; }
- (NSImage *)image { return _image; }
- (void)setImage:(NSImage *)value { _image = value; }
- (NSMenu *)menu { return _menu; }
- (void)setMenu:(NSMenu *)value { _menu = value; }
- (BOOL)allowsFullSwipe { return _allowsFullSwipe; }
- (void)setAllowsFullSwipe:(BOOL)value { _allowsFullSwipe = value != NO; }
- (NSTableViewRowActionHandler)_handler { return _handler; }

- (id)copyWithZone:(NSZone *)zone
{
    NSTableViewRowAction *copy = [[[self class] allocWithZone:zone] init];
    copy->_style = _style;
    copy->_title = [_title copy];
    copy->_handler = [_handler copy];
    copy->_backgroundColor = [_backgroundColor copy];
    copy->_image = _image;
    copy->_menu = _menu;
    copy->_allowsFullSwipe = _allowsFullSwipe;
    return copy;
}
@end
