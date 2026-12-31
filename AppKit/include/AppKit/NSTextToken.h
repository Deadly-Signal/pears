// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>

@class NSImage, NSMenu, NSString;

@interface NSTextToken : NSObject <NSCopying> {
@protected
    id _representedObject;
    NSString *_title;
    NSImage *_image;
    NSMenu *_menu;
}
@property (copy, nonatomic) id representedObject;
@property (copy, nonatomic) NSString *title;
@property (copy, nonatomic) NSImage *image;
@property (retain, nonatomic) NSMenu *menu;
- (instancetype)initWithRepresentedObject:(id)object title:(NSString *)title;
- (instancetype)initWithRepresentedValue:(id)value title:(NSString *)title;
@end
