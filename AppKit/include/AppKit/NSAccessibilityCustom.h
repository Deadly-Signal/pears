// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSAccessibility.h>
#import <AppKit/NSAccessibilityElement.h>
#import <Foundation/NSRange.h>
#import <Foundation/NSValue.h>
#import <Foundation/NSString.h>
#import <Foundation/NSDictionary.h>

@class NSView, NSColor;

NS_ASSUME_NONNULL_BEGIN
@interface NSAccessibilityCustomAction : NSObject {
@private
    NSString *_name;
    __weak id _target;
    id _handler;
    SEL _selector;
}
@property (copy) NSString *name;
@property (copy, nullable) signed char (^handler)(void);
@property (weak, nullable) id target;
@property SEL selector;
- (instancetype)initWithName:(NSString *)name handler:(signed char (^)(void))handler;
- (instancetype)initWithName:(NSString *)name target:(id)target selector:(SEL)selector;
- (id)_accessibilityCustomActionIdentifier;
- (signed char)accessibilityPerformAction;
@end

@interface NSAccessibilityCustomChooser : NSObject {
@private NSString *_name; id _itemSearchBlock;
}
@property (copy, nonatomic) NSString *name;
@property (copy, nonatomic) id itemSearchBlock;
- (instancetype)initWithName:(NSString *)name itemSearchBlock:(id)block;
@end

@interface NSAccessibilityCustomChooserItemResult : NSObject {
@private __weak id _targetElement; NSValue *_targetRange; NSString *_descriptionOverride;
}
@property (weak, nonatomic, nullable) id targetElement;
@property (retain, nonatomic, nullable) NSValue *targetRange;
@property (copy, nonatomic, nullable) NSString *descriptionOverride;
- (instancetype)initWithTargetElement:(id)element targetRange:(NSValue *)range;
@end

@interface NSAccessibilityCustomChooserSearchPredicate : NSObject {
@private NSAccessibilityCustomChooserItemResult *_currentItem; long long _searchDirection; NSString *_filterText;
}
@property (retain, nonatomic, nullable) NSAccessibilityCustomChooserItemResult *currentItem;
@property (nonatomic) long long searchDirection;
@property (copy, nonatomic, nullable) NSString *filterText;
@end

@interface NSAccessibilityCustomRotor : NSObject {
@private long long _type; NSString *_label; __weak id _itemSearchDelegate; __weak id _itemLoadingDelegate;
}
@property long long type;
@property (copy, nullable) NSString *label;
@property (weak, nullable) id<NSAccessibilityCustomRotorItemSearchDelegate> itemSearchDelegate;
@property (weak, nullable) id<NSAccessibilityElementLoading> itemLoadingDelegate;
- (instancetype)initWithLabel:(NSString *)label itemSearchDelegate:(id _Nullable)delegate;
- (instancetype)initWithRotorType:(long long)type itemSearchDelegate:(id _Nullable)delegate;
@end

@interface NSAccessibilityCustomRotorItemResult : NSObject {
@private __weak id _targetElement; NSRange _targetRange; NSString *_customLabel; id _itemLoadingToken;
}
@property (readonly, weak, nullable) id targetElement;
@property (readonly, nullable) id itemLoadingToken;
@property NSRange targetRange;
@property (copy, nullable) NSString *customLabel;
- (instancetype)initWithTargetElement:(id)element;
- (instancetype)initWithItemLoadingToken:(id)token customLabel:(NSString *)label;
@end

@interface NSAccessibilityCustomRotorSearchParameters : NSObject {
@private NSAccessibilityCustomRotorItemResult *_currentItem; long long _searchDirection; NSString *_filterString;
}
@property (retain, nullable) NSAccessibilityCustomRotorItemResult *currentItem;
@property long long searchDirection;
@property (copy, nullable) NSString *filterString;
@end

@interface NSAccessibilityCustomChooserSearchPredicate (PearsSelection)
- (signed char)selectCurrentItem;
@end

@interface NSAccessibilityMockUIElement : NSAccessibilityElement {
@private NSString *_role; NSString *_subrole; id _parent;
}
+ (instancetype)elementWithRole:(NSString *)role parent:(id _Nullable)parent;
+ (instancetype)elementWithRole:(NSString *)role subrole:(NSString * _Nullable)subrole parent:(id _Nullable)parent;
- (instancetype)initWithRole:(NSString *)role parent:(id _Nullable)parent;
- (instancetype)initWithRole:(NSString *)role subrole:(NSString * _Nullable)subrole parent:(id _Nullable)parent;
- (NSArray *)accessibilityAttributeNames;
- (id _Nullable)accessibilityAttributeValue:(NSString *)attribute;
- (NSArray *)accessibilityActionNames;
- (NSString *)accessibilityActionDescription:(NSString *)action;
- (void)accessibilityPerformAction:(NSString *)action;
- (signed char)accessibilityIsIgnored;
@end

@interface NSAccessibilityProxy : NSObject
- (instancetype)initWithRealElement:(id _Nullable)element;
- (id)realElement;
- (id)accessibilityAttributeValue:(NSString *)attribute;
- (void)accessibilitySetValue:(id)value forAttribute:(NSString *)attribute;
- (NSArray *)accessibilityAttributeNames;
- (NSArray *)accessibilityActionNames;
- (void)accessibilityPerformAction:(NSString *)action;
- (signed char)accessibilityIsIgnored;
@end

@interface NSAccessibilityRemoteUIElement : NSObject {
@private void *_elementRef; id _windowUIElement; id _topLevelUIElement; __weak NSView *_presenterView;
}
@property (retain, nullable) id windowUIElement;
@property (retain, nullable) id topLevelUIElement;
@property (weak, nullable) NSView *presenterView;
+ (void)setRemoteUIApp:(signed char)uiapp;
+ (signed char)isRemoteUIApp;
+ (void)registerRemoteUIProcessIdentifier:(int)identifier;
+ (void)unregisterRemoteUIProcessIdentifier:(int)identifier;
+ (id _Nullable)remoteTokenForLocalUIElement:(id)element;
- (instancetype)initWithAXUIElement:(void *)element;
- (instancetype)initWithRemoteToken:(id)token;
- (void *)AXUIElement;
- (int)processIdentifier;
- (NSArray *)accessibilityAttributeNames;
- (id _Nullable)accessibilityAttributeValue:(NSString *)attribute;
- (id _Nullable)accessibilityFocusedUIElement;
- (id _Nullable)accessibilityHitTest:(NSPoint)point;
- (signed char)accessibilityIsIgnored;
- (signed char)accessibilityIsAttributeSettable:(NSString *)attribute;
@end

@interface NSAccessibilityAXUIElementWrapper : NSObject {
@private void *_elementRef;
}
- (instancetype)initWithAXUIElement:(void *)element;
- (void *)AXUIElement;
- (NSArray *)accessibilityAttributeNames;
- (id _Nullable)accessibilityAttributeValue:(NSString *)attribute;
- (signed char)accessibilityIsIgnored;
- (id _Nullable)accessibilityWindowAttributeValueHelper;
- (id _Nullable)accessibilityTopLevelUIElementAttributeValueHelper;
@end

@interface NSAccessibilityColorUtilities : NSObject
+ (NSString *)accessibilityValueStringForRed:(double)value;
+ (NSString *)accessibilityValueStringForGreen:(double)value;
+ (NSString *)accessibilityValueStringForBlue:(double)value;
+ (NSString *)accessibilityValueStringForHue:(double)value;
+ (NSString *)accessibilityValueStringForSaturation:(double)value;
+ (NSString *)accessibilityValueStringForBrightness:(double)value;
+ (NSString *)accessibilityValueStringForAlpha:(double)value;
+ (NSString *)accessibilityValueStringForCyan:(double)value;
+ (NSString *)accessibilityValueStringForMagenta:(double)value;
+ (NSString *)accessibilityValueStringForYellow:(double)value;
+ (NSString *)accessibilityValueStringForBlack:(double)value;
+ (NSString *)accessibilityValueStringForGrayscale:(double)value;
+ (double)redValueFromAccessibilityValueString:(NSString *)string;
+ (double)greenValueFromAccessibilityValueString:(NSString *)string;
+ (double)blueValueFromAccessibilityValueString:(NSString *)string;
+ (double)hueValueFromAccessibilityValueString:(NSString *)string;
+ (double)saturationValueFromAccessibilityValueString:(NSString *)string;
+ (double)brightnessValueFromAccessibilityValueString:(NSString *)string;
+ (double)alphaValueFromAccessibilityValueString:(NSString *)string;
+ (double)cyanValueFromAccessibilityValueString:(NSString *)string;
+ (double)magentaValueFromAccessibilityValueString:(NSString *)string;
+ (double)yellowValueFromAccessibilityValueString:(NSString *)string;
+ (double)blackValueFromAccessibilityValueString:(NSString *)string;
+ (double)grayscaleValueFromAccessibilityValueString:(NSString *)string;
+ (NSString *)hexValueForColor:(NSColor *)color;
@end
NS_ASSUME_NONNULL_END
