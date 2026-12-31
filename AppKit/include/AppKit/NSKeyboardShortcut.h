// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSCoder.h>
#import <Foundation/NSString.h>

@class NSMenuItem;
@interface NSKeyboardShortcut : NSObject <NSCopying, NSCoding> {
@private
    NSString *_keyEquivalent;
    unsigned long long _modifierMask;
}
+ (instancetype)shortcutWithKeyEquivalent:(NSString *)equivalent
                             modifierMask:(unsigned long long)mask;
+ (instancetype)emptyShortcut;
+ (instancetype)preferredShortcutForItem:(NSMenuItem *)item;
- (instancetype)initWithKeyEquivalent:(NSString *)equivalent
                         modifierMask:(unsigned long long)mask;
@property (readonly, copy) NSString *keyEquivalent;
@property (readonly) unsigned long long modifierMask;
@property (readonly, copy) NSString *localizedDisplayName;
@property (readonly, copy) NSString *localizedKeyEquivalentDisplayName;
@property (readonly, copy) NSString *localizedModifierMaskDisplayName;
- (NSString *)localizedDescription;
- (NSString *)displayName;
- (void)encodeWithCoder:(NSCoder *)coder;
- (instancetype)initWithCoder:(NSCoder *)coder;
@end
