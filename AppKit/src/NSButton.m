// SPDX-License-Identifier: MIT
#import <AppKit/NSButton.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>

static char PearsButtonTitleKey;
static char PearsButtonStateKey;
static char PearsButtonBorderedKey;
static char PearsButtonImageKey;

@implementation NSButton

- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    if (self != nil) {
        self.title = @"";
        self.state = 0;
        self.bordered = YES;
    }
    return self;
}

- (NSString *)title
{
    return objc_getAssociatedObject(self, &PearsButtonTitleKey) ?: @"";
}

- (void)setTitle:(NSString *)title
{
    objc_setAssociatedObject(self, &PearsButtonTitleKey, title,
                             OBJC_ASSOCIATION_COPY_NONATOMIC);
}

- (NSInteger)state
{
    return [objc_getAssociatedObject(self, &PearsButtonStateKey) integerValue];
}

- (void)setState:(NSInteger)state
{
    objc_setAssociatedObject(self, &PearsButtonStateKey, @(state),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (BOOL)isBordered
{
    NSNumber *value = objc_getAssociatedObject(self, &PearsButtonBorderedKey);
    return value == nil || value.boolValue;
}

- (void)setBordered:(BOOL)bordered
{
    objc_setAssociatedObject(self, &PearsButtonBorderedKey, @(bordered),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (NSImage *)image
{
    return objc_getAssociatedObject(self, &PearsButtonImageKey);
}

- (void)setImage:(NSImage *)image
{
    objc_setAssociatedObject(self, &PearsButtonImageKey, image,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

@end
