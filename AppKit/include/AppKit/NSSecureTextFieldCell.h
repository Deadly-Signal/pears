// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSTextFieldCell.h>

@class NSData;

@interface NSSecureTextFieldCell : NSTextFieldCell {
@private
    signed char _echosBullets;
}
@property (nonatomic) BOOL echosBullets;
@property (nonatomic, getter=isKernelSecureMode) BOOL kernelSecureMode;
@property (nonatomic, readonly) NSData *passwordSessionValue;
- (unsigned short)_bulletCharacter;
- (void)_setBulletCharacter:(unsigned short)character;
- (NSInteger)_textEntryMode;
- (BOOL)validatePasswordSessionValue:(id)value;
@end
