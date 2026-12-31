// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSString.h>
@interface NSTouchBarCustomizableConfiguration : NSObject <NSCopying> {
    NSString *_identifier; NSArray *_defaultItemIdentifiers, *_allowedItemIdentifiers;
    NSArray *_requiredItemIdentifiers, *_customizedItemIdentifiers;
}
@property (readonly, copy) NSArray *presentedItemIdentifiers;
@property (copy) NSString *identifier;
@property (copy) NSArray *defaultItemIdentifiers;
@property (copy) NSArray *allowedItemIdentifiers;
@property (copy) NSArray *requiredItemIdentifiers;
@property (copy, getter=_customizedItemIdentifiers, setter=_setCustomizedItemIdentifiers:) NSArray *_customizedItemIdentifiers;
- (instancetype)initWithIdentifier:(NSString *)identifier;
- (void)_resetCustomization;
@end
