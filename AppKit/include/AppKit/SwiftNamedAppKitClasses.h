// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSView.h>
#import <AppKit/NSLinearGradientView.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSObject.h>
#import <Foundation/NSString.h>

@class NSCoder;
@class NSColor;

NS_ASSUME_NONNULL_BEGIN

// These source-level identifiers intentionally match Swift's ObjC runtime names.
// Clang emits _OBJC_CLASS_$_<identifier> and _OBJC_METACLASS_$_<identifier>.
@interface _TtC6AppKit17NSLivingColorView : NSView
- (instancetype)initWithCoder:(NSCoder *)coder;
- (instancetype)initWithFrame:(NSRect)frame;
@end

@interface _TtC6AppKit24UnbridgedMenuBarSettings : NSObject <NSSecureCoding>
@property (nonatomic, copy) NSArray<NSDictionary<NSString *, id> *> *perMenuBarSettings;
@property (nonatomic, copy) NSDictionary<NSString *, id> *globalSettings;
@property (nonatomic, copy) NSString *applicationTitle;
+ (BOOL)supportsSecureCoding;
- (instancetype)init;
- (nullable instancetype)initWithCoder:(NSCoder *)coder;
- (void)encodeWithCoder:(NSCoder *)coder;
@end

@interface _TtC6AppKit34_NSIntelligenceUIWashAnimationView : NSView
{
@private
    NSInteger _animationCount;
    void (^_animationCompletionHandler)(void);
    NSLinearGradientView *_gradientView;
}
@property (nonatomic) signed char clipsToBounds;
- (instancetype)initWithCoder:(NSCoder *)coder;
- (instancetype)initWithFrame:(NSRect)frame;
- (void)animateWithStartColor:(NSColor *)startColor
                     endColor:(NSColor *)endColor
            completionHandler:(nullable void (^)(void))completionHandler;
- (void)animateWithStartColor:(NSColor *)startColor
                     endColor:(NSColor *)endColor
         normalizedStartPoint:(NSPoint)startPoint
           normalizedEndPoint:(NSPoint)endPoint
            completionHandler:(nullable void (^)(void))completionHandler;
@end

@interface _TtCO6AppKit14IntelligenceUI15PromptEntryView : NSView
- (instancetype)initWithCoder:(NSCoder *)coder;
- (instancetype)initWithFrame:(NSRect)frame;
@end

NS_ASSUME_NONNULL_END
