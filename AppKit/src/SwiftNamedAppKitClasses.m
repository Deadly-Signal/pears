// SPDX-License-Identifier: MIT
#import <AppKit/SwiftNamedAppKitClasses.h>
#import <Foundation/NSCoder.h>

@implementation _TtC6AppKit17NSLivingColorView
- (instancetype)initWithCoder:(NSCoder *)coder {
    (void)coder;
    return [super initWithFrame:NSZeroRect];
}
- (instancetype)initWithFrame:(NSRect)frame {
    return [super initWithFrame:frame];
}
// TODO: Reimplement the Tahoe living-color rendering and its Swift-backed state.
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
        _perMenuBarSettings = [coder decodeObjectOfClass:[NSArray class] forKey:@"perMenuBarSettings"] ?: @[];
        _globalSettings = [coder decodeObjectOfClass:[NSDictionary class] forKey:@"globalSettings"] ?: @{};
        _applicationTitle = [coder decodeObjectOfClass:[NSString class] forKey:@"applicationTitle"] ?: @"";
    }
    return self;
}
- (void)encodeWithCoder:(NSCoder *)coder {
    [coder encodeObject:self.perMenuBarSettings forKey:@"perMenuBarSettings"];
    [coder encodeObject:self.globalSettings forKey:@"globalSettings"];
    [coder encodeObject:self.applicationTitle forKey:@"applicationTitle"];
}
// TODO: Match Tahoe's secure-coding key schema and allowed nested collection classes.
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
    (void)startColor;
    (void)endColor;
    // TODO: Animate the gradient wash and maintain overlapping-animation state.
    if (completionHandler != nil) {
        completionHandler();
    }
}
- (void)animateWithStartColor:(NSColor *)startColor
                     endColor:(NSColor *)endColor
         normalizedStartPoint:(NSPoint)startPoint
           normalizedEndPoint:(NSPoint)endPoint
            completionHandler:(void (^)(void))completionHandler {
    (void)startPoint;
    (void)endPoint;
    [self animateWithStartColor:startColor endColor:endColor completionHandler:completionHandler];
}
@end

@implementation _TtCO6AppKit14IntelligenceUI15PromptEntryView
- (instancetype)initWithCoder:(NSCoder *)coder {
    (void)coder;
    return [super initWithFrame:NSZeroRect];
}
- (instancetype)initWithFrame:(NSRect)frame {
    return [super initWithFrame:frame];
}
// TODO: Reimplement prompt text handling, ambiguity resolution, and layout.
@end
