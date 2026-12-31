// SPDX-License-Identifier: MIT
#import <AppKit/SwiftNamedAppKitClasses.h>
#import <AppKit/NSAnimation.h>
#import <AppKit/NSGradient.h>
#import <Foundation/NSCoder.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSData.h>
#import <Foundation/NSDate.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSNull.h>
#import <Foundation/NSSet.h>

@interface NSView (SwiftNamedAppKitCoderSupport)
- (instancetype)initWithCoder:(NSCoder *)coder;
@end

@implementation _TtC6AppKit17NSLivingColorView
- (instancetype)initWithCoder:(NSCoder *)coder {
    return [super initWithCoder:coder];
}
- (instancetype)initWithFrame:(NSRect)frame {
    return [super initWithFrame:frame];
}
// TODO: Implement the static/orbital child renderers; their Swift-backed
// storage and rendering protocols are not exposed by this clean-room surface.
@end

@implementation _TtC6AppKit24UnbridgedMenuBarSettings
+ (BOOL)supportsSecureCoding {
    return YES;
}
- (instancetype)init {
    self = [super init];
    if (self != nil) {
        _perMenuBarSettings = @[];
        _globalSettings = @{};
        _applicationTitle = @"";
    }
    return self;
}
- (instancetype)initWithCoder:(NSCoder *)coder {
    self = [super init];
    if (self != nil) {
        NSSet *settingClasses = [NSSet setWithObjects:[NSArray class], [NSDictionary class],
                                 [NSString class], [NSNumber class], [NSData class],
                                 [NSDate class], [NSNull class], nil];
        id perMenuBarSettings = [coder decodeObjectOfClasses:settingClasses
                                                      forKey:@"perMenuBarSettings"];
        id globalSettings = [coder decodeObjectOfClasses:settingClasses
                                                   forKey:@"globalSettings"];
        id applicationTitle = [coder decodeObjectOfClass:[NSString class]
                                                   forKey:@"applicationTitle"];
        _perMenuBarSettings = [perMenuBarSettings isKindOfClass:[NSArray class]]
            ? perMenuBarSettings : @[];
        _globalSettings = [globalSettings isKindOfClass:[NSDictionary class]]
            ? globalSettings : @{};
        _applicationTitle = [applicationTitle isKindOfClass:[NSString class]]
            ? applicationTitle : @"";
    }
    return self;
}
- (void)encodeWithCoder:(NSCoder *)coder {
    [coder encodeObject:self.perMenuBarSettings forKey:@"perMenuBarSettings"];
    [coder encodeObject:self.globalSettings forKey:@"globalSettings"];
    [coder encodeObject:self.applicationTitle forKey:@"applicationTitle"];
}
@end

@implementation _TtC6AppKit34_NSIntelligenceUIWashAnimationView
- (instancetype)initWithCoder:(NSCoder *)coder {
    (void)coder;
    return [super initWithFrame:NSZeroRect];
}
- (instancetype)initWithFrame:(NSRect)frame {
    return [super initWithFrame:frame];
}
- (signed char)clipsToBounds {
    return [super clipsToBounds] ? 1 : 0;
}
- (void)setClipsToBounds:(signed char)value {
    [super setClipsToBounds:value != 0];
}
- (void)animateWithStartColor:(NSColor *)startColor
                     endColor:(NSColor *)endColor
            completionHandler:(void (^)(void))completionHandler {
    [self animateWithStartColor:startColor endColor:endColor
            normalizedStartPoint:NSMakePoint(0.0, 0.5)
              normalizedEndPoint:NSMakePoint(1.0, 0.5)
             completionHandler:completionHandler];
}
- (void)animateWithStartColor:(NSColor *)startColor
                     endColor:(NSColor *)endColor
         normalizedStartPoint:(NSPoint)startPoint
           normalizedEndPoint:(NSPoint)endPoint
            completionHandler:(void (^)(void))completionHandler {
    if (startColor == nil || endColor == nil) {
        if (completionHandler != nil) completionHandler();
        return;
    }
    if (_gradientView == nil) {
        _gradientView = [[NSLinearGradientView alloc] initWithFrame:self.bounds];
        _gradientView.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
        [self addSubview:_gradientView];
    }
    _gradientView.gradient = [[NSGradient alloc] initWithStartingColor:startColor endingColor:endColor];
    _gradientView.normalizedGradientStartPoint = startPoint;
    _gradientView.normalizedGradientEndPoint = endPoint;
    _gradientView.alphaValue = 1.0;
    _animationCount++;
    _animationCompletionHandler = [completionHandler copy];
    [NSAnimationContext runAnimationGroup:^(NSAnimationContext *context) {
        // TODO: Measure Tahoe's wash duration; 0.45s is a visual approximation.
        context.duration = 0.45;
        context.allowsImplicitAnimation = YES;
        self->_gradientView.alphaValue = 0.0;
    } completionHandler:^{
        if (self->_animationCount > 0) self->_animationCount--;
        if (self->_animationCount == 0) {
            [self->_gradientView removeFromSuperview];
            self->_gradientView = nil;
            void (^finished)(void) = self->_animationCompletionHandler;
            self->_animationCompletionHandler = nil;
            if (finished != nil) finished();
        }
    }];
}
@end

@implementation _TtCO6AppKit14IntelligenceUI15PromptEntryView
- (instancetype)initWithCoder:(NSCoder *)coder {
    return [super initWithCoder:coder];
}
- (instancetype)initWithFrame:(NSRect)frame {
    return [super initWithFrame:frame];
}
// TODO: Implement prompt text, suggestion/ambiguity delegates, and Tahoe's
// measured entry layout; the Swift-owned state and layout are not reconstructed.
@end
