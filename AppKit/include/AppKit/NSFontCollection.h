// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>

@class NSArray;
@class NSDictionary;
@class NSString;

typedef NS_ENUM(unsigned long, NSFontCollectionVisibility) {
    NSFontCollectionVisibilityProcess = 0,
    NSFontCollectionVisibilityUser = 1,
    NSFontCollectionVisibilityComputer = 2
};

FOUNDATION_EXPORT NSString * const NSFontCollectionAllFonts;
FOUNDATION_EXPORT NSString * const NSFontCollectionUser;
FOUNDATION_EXPORT NSString * const NSFontCollectionFavorites;
FOUNDATION_EXPORT NSString * const NSFontCollectionRecentlyUsed;
FOUNDATION_EXPORT NSString * const NSFontCollectionHidden;
FOUNDATION_EXPORT NSString * const NSFontCollectionDidChangeNotification;
FOUNDATION_EXPORT NSString * const NSFontCollectionNameKey;
FOUNDATION_EXPORT NSString * const NSFontCollectionOldNameKey;
FOUNDATION_EXPORT NSString * const NSFontCollectionVisibilityKey;
FOUNDATION_EXPORT NSString * const NSFontCollectionWasRenamed;
FOUNDATION_EXPORT NSString * const NSFontCollectionWasHidden;
FOUNDATION_EXPORT NSString * const NSFontCollectionWasShown;

@interface NSFontCollection : NSObject <NSCopying, NSMutableCopying, NSSecureCoding, NSCoding>
+ (instancetype)fontCollectionWithName:(NSString *)name;
+ (instancetype)fontCollectionWithName:(NSString *)name visibility:(NSFontCollectionVisibility)visibility;
+ (instancetype)fontCollectionWithDescriptors:(NSArray *)descriptors;
+ (instancetype)fontCollectionWithLocale:(id)locale;
+ (instancetype)fontCollectionWithAllAvailableDescriptors;
+ (NSArray *)allFontCollectionNames;
+ (NSArray *)archivableDescriptorsFrom:(id)from;
+ (BOOL)hideFontCollectionWithName:(NSString *)name visibility:(NSFontCollectionVisibility)visibility error:(id *)error;
+ (BOOL)renameFontCollectionWithName:(NSString *)name visibility:(NSFontCollectionVisibility)visibility toName:(NSString *)newName error:(id *)error;
+ (BOOL)showFontCollection:(NSFontCollection *)collection withName:(NSString *)name visibility:(NSFontCollectionVisibility)visibility error:(id *)error;
- (instancetype)initWithDescriptors:(NSArray *)descriptors;
- (instancetype)initWithLocale:(id)locale;
- (instancetype)initWithAllAvailableDescriptors;
- (NSArray *)queryDescriptors;
- (NSArray *)matchingDescriptors;
- (NSArray *)matchingDescriptorsWithOptions:(NSDictionary *)options;
- (NSArray *)matchingDescriptorsForFamily:(NSString *)family;
- (NSArray *)matchingDescriptorsForFamily:(NSString *)family options:(NSDictionary *)options;
- (NSArray *)exclusionDescriptors;
- (NSDictionary *)collectionAttributes;
@property (nonatomic, readonly, retain) id locale;
@end
