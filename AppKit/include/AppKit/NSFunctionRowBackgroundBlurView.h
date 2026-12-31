// SPDX-License-Identifier: MIT
#import <AppKit/NSView.h>

@interface NSFunctionRowBackgroundBlurView : NSView {
@private
    id _container;
    id _backdrop;
    CGFloat _blurRadius;
}
@property CGFloat blurRadius;
+ (id)defaultAnimationForKey:(NSString *)key;
- (Class)_animatorClass;
- (id)makeBackingLayer;
@end
