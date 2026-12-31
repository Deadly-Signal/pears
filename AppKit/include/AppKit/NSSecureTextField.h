// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSTextField.h>

@interface NSSecureTextField : NSTextField {
@private
    signed char _shouldShowIndicators;
}
+ (Class)cellClass;
+ (void)setCellClass:(Class)cellClass;
+ (BOOL)allowsWritingTools;
- (unsigned short)_bulletCharacter;
- (void)_setBulletCharacter:(unsigned short)character;
- (BOOL)_shouldShowIndicators;
- (void)_setShouldShowIndicators:(BOOL)indicators;
@end
