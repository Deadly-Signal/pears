// SPDX-License-Identifier: MIT
// Exercise Tahoe image-cell/view layout, property validation, and symbols.
#import <AppKit/NSImageCell.h>
#import <AppKit/NSImageSymbolConfiguration.h>
#import <AppKit/NSImageView.h>
#import <AppKit/NSImage.h>
#import <objc/runtime.h>

static ptrdiff_t PearsOffset(Class cls, const char *name)
{
    Ivar ivar = class_getInstanceVariable(cls, name);
    return ivar == NULL ? -1 : ivar_getOffset(ivar);
}

int main(void)
{
    if (PearsOffset([NSImageCell class], "_animationState") != 0xa0 ||
        PearsOffset([NSImageCell class], "_icFlags") != 0xa8 ||
        PearsOffset([NSImageCell class], "_symbolFont") != 0xb0 ||
        PearsOffset([NSImageCell class], "_scaledImage") != 0xd8)
        return 1;
    if (PearsOffset([NSImageView class], "_ivFlags") != 0x254 ||
        PearsOffset([NSImageView class], "_target") != 0x258 ||
        PearsOffset([NSImageView class], "_preferredImageDynamicRange") != 0x268)
        return 2;

    NSImage *image = [[NSImage alloc] initWithSize:NSMakeSize(20.0, 10.0)];
    image.accessibilityDescription = @"A test symbol";
    image.template = YES;
    NSImageCell *cell = [[NSImageCell alloc] initImageCell:image];
    cell.imageAlignment = 999;
    cell.imageScaling = 999;
    cell.imageFrameStyle = 999;
    if (cell.imageAlignment != NSImageAlignCenter ||
        cell.imageScaling != NSImageScaleProportionallyDown ||
        cell.imageFrameStyle != NSImageFrameNone)
        return 3;
    cell.imageScaling = NSImageScaleNone;
    if (!NSEqualRects([cell imageRectForBounds:NSMakeRect(0, 0, 80, 40)],
                      NSMakeRect(30, 15, 20, 10)))
        return 4;

    NSImageSymbolConfiguration *configuration =
        [NSImageSymbolConfiguration configurationWithPointSize:18.0 weight:0.0];
    cell.symbolConfiguration = configuration;
    if (cell.symbolConfiguration == nil ||
        ![cell.accessibilityDescription isEqualToString:@"A test symbol"])
        return 5;

    NSImageView *view = [NSImageView imageViewWithImage:image];
    view.imageAlignment = 999;
    view.imageScaling = 999;
    view.imageFrameStyle = 999;
    view.symbolConfiguration = configuration;
    view.allowsCutCopyPaste = 1;
    view.editable = 1;
    view.preferredImageDynamicRange = 2;
    if (view.imageAlignment != NSImageAlignCenter ||
        view.imageScaling != NSImageScaleProportionallyDown ||
        view.imageFrameStyle != NSImageFrameNone ||
        !view.allowsCutCopyPaste || !view.isEditable ||
        view.preferredImageDynamicRange != 2 ||
        ![view.accessibilityLabel isEqualToString:@"A test symbol"])
        return 6;
    view.image = nil;
    if (view.image != nil || view.intrinsicContentSize.width >= 0.0)
        return 7;
    return 0;
}
