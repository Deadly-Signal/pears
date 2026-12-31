// SPDX-License-Identifier: MIT
#import <AppKit/NSBindingSelectionMarker.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSString.h>
#import <Foundation/NSMutableDictionary.h>
#import <objc/runtime.h>

@implementation NSBindingSelectionMarker
+ (instancetype)multipleValuesSelectionMarker { static id value; @synchronized (self) { if (value == nil) value = [self new]; } return value; }
+ (instancetype)noSelectionMarker { static id value; @synchronized (self) { if (value == nil) value = [self new]; } return value; }
+ (instancetype)notApplicableSelectionMarker { static id value; @synchronized (self) { if (value == nil) value = [self new]; } return value; }
+ (void)setDefaultPlaceholder:(id)placeholder forMarker:(id)marker onClass:(Class)class withBinding:(NSString *)binding {
    if (class == Nil || marker == nil || binding == nil) return;
    NSMutableDictionary *values = objc_getAssociatedObject(class, _cmd);
    if (values == nil) { values = [NSMutableDictionary dictionary]; objc_setAssociatedObject(class, _cmd, values, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
    NSString *key = [NSString stringWithFormat:@"%@:%@", NSStringFromClass([marker class]), binding];
    if (placeholder != nil) values[key] = placeholder; else [values removeObjectForKey:key];
}
+ (id)defaultPlaceholderForMarker:(id)marker onClass:(Class)class withBinding:(NSString *)binding {
    if (class == Nil || marker == nil || binding == nil) return nil;
    NSDictionary *values = objc_getAssociatedObject(class, @selector(setDefaultPlaceholder:forMarker:onClass:withBinding:));
    return values[[NSString stringWithFormat:@"%@:%@", NSStringFromClass([marker class]), binding]];
}
- (id)copyWithZone:(NSZone *)zone { (void)zone; return self; }
@end
