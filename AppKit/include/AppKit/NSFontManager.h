// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>

@class NSArray;
@class NSFont;
@class NSFontPanel;
@class NSString;

@interface NSFontManager : NSObject {
@private
    NSFontPanel *_panel;
    SEL _action;
    id _actionOrigin;
    id _target;
    NSFont *_selFont;
    struct {
        unsigned int multipleFont : 1;
        unsigned int disabled : 1;
        unsigned int senderTagMode : 2;
        unsigned int _RESERVED : 12;
    } _fmFlags;
    id _delegate;
    id _collections;
}
+ (instancetype)sharedFontManager;
+ (void)setFontManagerFactory:(Class)factory;
@property (readonly, getter=isMultiple) BOOL multiple;
@property (readonly) NSFont *selectedFont;
@property (readonly) NSFont *currentFont;
@property (readonly, copy) NSArray *availableFonts;
@property (readonly, copy) NSArray *availableFontFamilies;
@property (readonly, copy) NSArray *collectionNames;
@property (getter=isEnabled) BOOL enabled;
@property SEL action;
@property id delegate;
@property (weak) id target;
- (void)setSelectedFont:(NSFont *)font isMultiple:(BOOL)multiple;
- (NSFont *)convertFont:(NSFont *)font;
- (NSFont *)convertFont:(NSFont *)font toSize:(double)size;
- (NSFont *)convertWeight:(BOOL)upFlag ofFont:(NSFont *)font;
- (NSFont *)convertFont:(NSFont *)font toHaveTrait:(unsigned long long)trait;
- (NSFont *)convertFont:(NSFont *)font toNotHaveTrait:(unsigned long long)trait;
- (NSFont *)convertFont:(NSFont *)font toFamily:(NSString *)family;
- (NSFont *)convertFont:(NSFont *)font toFace:(NSString *)face;
- (NSFont *)convertFont:(NSFont *)font toApproximateTraits:(unsigned long long)traits;
- (NSArray *)availableFontNamesWithTraits:(unsigned long long)traits;
- (unsigned long long)traitsOfFont:(NSFont *)font;
- (long long)weightOfFont:(NSFont *)font;
- (NSFont *)fontWithFamily:(NSString *)family traits:(unsigned long long)traits weight:(long long)weight size:(double)size;
- (NSArray *)availableMembersOfFontFamily:(NSString *)family;
- (NSArray *)availableFontNamesMatchingFontDescriptor:(id)descriptor;
- (NSArray *)fontDescriptorsInCollection:(id)collection;
- (BOOL)addCollection:(id)collection options:(unsigned long long)options;
- (BOOL)removeCollection:(id)collection;
- (void)addFontDescriptors:(NSArray *)descriptors toCollection:(id)collection;
- (void)removeFontDescriptors:(NSArray *)descriptors fromCollection:(id)collection;
- (void)removeFontDescriptor:(id)descriptor fromCollection:(id)collection;
- (void)saveFontCollection:(id)collection;
- (void)saveFontCollection:(id)collection withName:(id)name;
- (void)noteFontCollectionsChanged;
- (NSString *)fontNameWithFamily:(NSString *)family traits:(unsigned long long)traits weight:(long long)weight;
- (BOOL)fontNamed:(NSString *)name hasTraits:(unsigned long long)traits;
- (unsigned long long)convertFontTraits:(unsigned long long)traits;
- (void)addFontTrait:(unsigned long long)trait;
- (void)removeFontTrait:(unsigned long long)trait;
- (void)modifyFont:(id)sender;
- (void)modifyFontTrait:(id)sender;
- (void)modifyFontViaPanel:(id)sender;
- (NSFontPanel *)fontPanel:(BOOL)create;
- (void)orderFrontFontPanel:(id)sender;
- (void)toggleFontPanelShown:(id)sender;
- (unsigned long long)currentFontAction;
- (BOOL)worksWhenModal;
- (id)convertAttributes:(id)attributes;
- (id)displayNameForCollectionWithName:(id)name;
- (id)fontMenu:(BOOL)create;
- (id)localizedNameForFamily:(id)family face:(id)face;
- (void)noteFontFavoritesChanged;
- (void)orderFrontFontOptionsPanel:(id)sender;
- (void)orderFrontStylesPanel:(id)sender;
- (void)setSelectedAttributes:(id)attributes isMultiple:(BOOL)multiple;
- (void)setSelectedAttributes:(id)attributes isMultiple:(BOOL)multiple inTextView:(id)view;
- (BOOL)validateMenuItem:(id)item;
- (BOOL)validateUserInterfaceItem:(id)item;
- (BOOL)sendAction;
@end
