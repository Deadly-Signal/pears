// SPDX-License-Identifier: MIT
#import <Foundation/NSObject.h>
@interface NSBindingSelectionMarker : NSObject <NSCopying>
+ (instancetype)multipleValuesSelectionMarker;
+ (instancetype)noSelectionMarker;
+ (instancetype)notApplicableSelectionMarker;
+ (id)defaultPlaceholderForMarker:(id)marker onClass:(Class)class withBinding:(NSString *)binding;
+ (void)setDefaultPlaceholder:(id)placeholder forMarker:(id)marker onClass:(Class)class withBinding:(NSString *)binding;
@end
