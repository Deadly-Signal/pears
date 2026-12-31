// SPDX-License-Identifier: MIT
#import <AppKit/NSScrubber.h>
#import <AppKit/NSImageView.h>
#import <AppKit/NSImage.h>
#import <AppKit/NSTextField.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>

static char PearsScrubberImageKey;
static char PearsScrubberImageAlignmentKey;
static char PearsScrubberTextTitleKey;

@implementation NSScrubberSelectionView
@end

@implementation NSScrubberTextItemView
- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    if (self != nil) {
        _textField = [[NSTextField alloc] initWithFrame:self.bounds];
        [_textField setEditable:NO];
        [_textField setSelectable:NO];
        [_textField setBordered:NO];
        [_textField setDrawsBackground:NO];
        [self addSubview:_textField];
    }
    return self;
}
- (NSTextField *)textField { return _textField; }
- (NSString *)title { return objc_getAssociatedObject(self, &PearsScrubberTextTitleKey); }
- (void)setTitle:(NSString *)value
{
    NSString *copy = [value copy];
    objc_setAssociatedObject(self, &PearsScrubberTextTitleKey, copy,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [_textField setStringValue:copy ?: @""];
}
- (BOOL)isFlipped { return YES; }
- (void)layout
{
    [super layout];
    [_textField setFrame:self.bounds];
}
@end

@implementation NSScrubberImageItemView
- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    if (self != nil) {
        _imageView = [[NSImageView alloc] initWithFrame:self.bounds];
        [self addSubview:_imageView];
    }
    return self;
}
- (NSImageView *)imageView { return _imageView; }
- (NSImage *)image { return objc_getAssociatedObject(self, &PearsScrubberImageKey); }
- (void)setImage:(NSImage *)value
{
    NSImage *copy = [value copy];
    objc_setAssociatedObject(self, &PearsScrubberImageKey, copy,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [_imageView setImage:copy];
}
- (NSUInteger)imageAlignment
{
    return [objc_getAssociatedObject(self, &PearsScrubberImageAlignmentKey) unsignedIntegerValue];
}
- (void)setImageAlignment:(NSUInteger)value
{
    objc_setAssociatedObject(self, &PearsScrubberImageAlignmentKey, @(value),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [_imageView setImageAlignment:value];
}
- (void)prepareForReuse
{
    [super prepareForReuse];
    self.image = nil;
}
- (void)layout
{
    [super layout];
    [_imageView setFrame:self.bounds];
}
@end
