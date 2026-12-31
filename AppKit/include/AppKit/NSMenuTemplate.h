// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSGeometry.h>

@class NSMenu;
@class NSMenuItem;
@class NSEvent;

@interface NSMenuTemplate : NSObject {
@private
    NSString *title;
    NSPoint location;
    id view;
    NSString *menuClassName;
    id supermenu;
    id realObject;
    id extension;
    signed char isWindowsMenu, isRequestMenu, isFontMenu, interfaceStyle;
    char *cMenuClassName;
    signed char disabled;
    id popupCell;
}
- (instancetype)initWithMenu:(NSMenu *)menu;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, retain) NSMenu *menu;
@property (nonatomic, assign) id owner;
- (NSInteger)numberOfItems;
- (void)popUpWithEvent:(NSEvent *)event;
@end
