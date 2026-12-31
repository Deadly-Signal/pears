// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSString.h>

@class NSButton;

@interface NSAlertAction : NSObject <NSCopying> {
@private
    signed char _enabled;
    NSString *_title;
    long long _style;
    NSString *_keyEquivalent;
    unsigned long long _keyEquivalentModifierMask;
    id _handler;
}
+ (instancetype)actionWithTitle:(NSString *)title style:(long long)style handler:(id)handler;
+ (void)_validateTitle:(NSString *)title style:(long long)style;
- (void)_configureButton:(NSButton *)button;
- (signed char)_fireOffAction;
@property (nonatomic, copy) NSString *title;
@property (nonatomic) long long style;
@property (nonatomic, copy) id handler;
@property (nonatomic, getter=isEnabled) signed char enabled;
@property (nonatomic, copy) NSString *keyEquivalent;
@property (nonatomic) unsigned long long keyEquivalentModifierMask;
@end
