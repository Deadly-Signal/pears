// SPDX-License-Identifier: MIT
#import <AppKit/NSImageView.h>
#import <AppKit/NSImage.h>
#import <AppKit/NSImageSymbolConfiguration.h>
#import <AppKit/NSGraphics.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSMenuItem.h>
#import <AppKit/NSCell.h>
#import <AppKit/NSPasteboard.h>
#import <Foundation/NSData.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <math.h>
#import <string.h>

static char PearsImageViewImageKey;
static char PearsImageViewAlignmentKey;
static char PearsImageViewScalingKey;
static char PearsImageViewFrameStyleKey;
static char PearsImageViewAnimatesKey;
static char PearsImageViewTemplateTintKey;
static char PearsImageViewContentTintKey;
static char PearsImageViewSymbolConfigurationKey;

@interface NSColor (PearsImageViewAppearanceColor)
+ (instancetype)separatorColor;
@end

@interface NSImage (NSImageViewPasteboardRepresentation)
- (NSData *)TIFFRepresentation;
@end

static NSString * const PearsImageViewTIFFPasteboardType = @"NSTIFFPboardType";

static unsigned long long PearsImageViewValue(id view, const void *key)
{
    NSNumber *number = objc_getAssociatedObject(view, key);
    return number == nil ? 0 : number.unsignedLongLongValue;
}

static void PearsSetImageViewValue(id view, const void *key,
                                   unsigned long long value)
{
    objc_setAssociatedObject(view, key, @(value), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static id PearsImageViewCell(NSImageView *view)
{
    Ivar cellIvar = class_getInstanceVariable([NSControl class], "_cell");
    return cellIvar == NULL ? nil : object_getIvar(view, cellIvar);
}

static void PearsImageViewForwardCellValue(NSImageView *view, SEL selector,
                                           unsigned long long value)
{
    id cell = PearsImageViewCell(view);
    if ([cell respondsToSelector:selector])
        ((void (*)(id, SEL, unsigned long long))objc_msgSend)(cell, selector, value);
}

static void PearsImageViewForwardCellAnimation(NSImageView *view, BOOL enabled)
{
    id cell = PearsImageViewCell(view);
    SEL selector = @selector(setAnimates:);
    if (![cell respondsToSelector:selector])
        return;
    if ([cell respondsToSelector:selector])
        ((void (*)(id, SEL, signed char))objc_msgSend)(cell, selector,
                                                       enabled ? 1 : 0);
}

static BOOL PearsImageViewRectsIntersect(NSRect first, NSRect second)
{
    if (!isfinite(first.origin.x) || !isfinite(first.origin.y) ||
        !isfinite(first.size.width) || !isfinite(first.size.height) ||
        !isfinite(second.origin.x) || !isfinite(second.origin.y) ||
        !isfinite(second.size.width) || !isfinite(second.size.height) ||
        first.size.width <= 0.0 || first.size.height <= 0.0 ||
        second.size.width <= 0.0 || second.size.height <= 0.0)
        return NO;
    return first.origin.x < second.origin.x + second.size.width &&
           second.origin.x < first.origin.x + first.size.width &&
           first.origin.y < second.origin.y + second.size.height &&
           second.origin.y < first.origin.y + first.size.height;
}

static NSRect PearsImageViewInsetRect(NSRect rect, double amount)
{
    if (amount <= 0.0)
        return rect;
    rect.origin.x += amount;
    rect.origin.y += amount;
    rect.size.width = fmax(0.0, rect.size.width - amount * 2.0);
    rect.size.height = fmax(0.0, rect.size.height - amount * 2.0);
    return rect;
}

static void PearsImageViewFillBorder(NSRect rect, double width, NSColor *color)
{
    width = fmin(width, fmin(rect.size.width, rect.size.height) / 2.0);
    if (color == nil || width <= 0.0)
        return;
    [color setFill];
    NSRectFill(NSMakeRect(rect.origin.x, rect.origin.y,
                          rect.size.width, width));
    NSRectFill(NSMakeRect(rect.origin.x, rect.origin.y + rect.size.height - width,
                          rect.size.width, width));
    NSRectFill(NSMakeRect(rect.origin.x, rect.origin.y + width,
                          width, fmax(0.0, rect.size.height - width * 2.0)));
    NSRectFill(NSMakeRect(rect.origin.x + rect.size.width - width,
                          rect.origin.y + width, width,
                          fmax(0.0, rect.size.height - width * 2.0)));
}

static void PearsDrawImageViewFrame(NSRect bounds, NSImageFrameStyle style,
                                    double width)
{
    // Resolve named system colors at draw time so appearance changes affect
    // existing views without changing the measured NSImageView layout.
    switch (style) {
        case NSImageFramePhoto:
            PearsImageViewFillBorder(bounds, 2.0, [NSColor grayColor]);
            PearsImageViewFillBorder(PearsImageViewInsetRect(bounds, 2.0),
                                     2.0, [NSColor whiteColor]);
            break;
        case NSImageFrameGrayBezel:
            PearsImageViewFillBorder(bounds, width, [NSColor grayColor]);
            break;
        case NSImageFrameGroove:
            PearsImageViewFillBorder(bounds, 1.0, [NSColor grayColor]);
            PearsImageViewFillBorder(PearsImageViewInsetRect(bounds, 1.0),
                                     1.0, [NSColor whiteColor]);
            break;
        case NSImageFrameButton:
            PearsImageViewFillBorder(bounds, 1.0, [NSColor grayColor]);
            PearsImageViewFillBorder(PearsImageViewInsetRect(bounds, 1.0),
                                     1.0, [NSColor controlBackgroundColor]);
            break;
        case NSImageFrameNone:
            break;
    }
}

static NSRect PearsImageViewDestinationRect(NSRect bounds, NSSize imageSize,
                                            NSImageScaling scaling,
                                            NSImageAlignment alignment,
                                            BOOL flipped)
{
    if (!isfinite(bounds.origin.x) || !isfinite(bounds.origin.y) ||
        !isfinite(bounds.size.width) || !isfinite(bounds.size.height) ||
        !isfinite(imageSize.width) || !isfinite(imageSize.height) ||
        bounds.size.width <= 0.0 || bounds.size.height <= 0.0 ||
        imageSize.width <= 0.0 || imageSize.height <= 0.0)
        return NSZeroRect;

    NSRect destination = bounds;
    if (scaling == NSImageScaleNone) {
        destination.size = imageSize;
    } else if (scaling == NSImageScaleProportionallyDown ||
               scaling == NSImageScaleProportionallyUpOrDown) {
        double scale = fmin(bounds.size.width / imageSize.width,
                            bounds.size.height / imageSize.height);
        if (scaling == NSImageScaleProportionallyDown)
            scale = fmin(scale, 1.0);
        destination.size = NSMakeSize(imageSize.width * scale,
                                      imageSize.height * scale);
    } else if (scaling == NSImageScaleAxesIndependently) {
        // The independent-axes mode fills the available content rectangle,
        // stretching each dimension separately rather than preserving aspect.
        destination.size = bounds.size;
    }

    if (alignment > NSImageAlignRight)
        alignment = NSImageAlignCenter;
    switch (alignment) {
        case NSImageAlignTopLeft:
        case NSImageAlignLeft:
        case NSImageAlignBottomLeft:
            destination.origin.x = bounds.origin.x;
            break;
        case NSImageAlignTopRight:
        case NSImageAlignRight:
        case NSImageAlignBottomRight:
            destination.origin.x = bounds.origin.x + bounds.size.width -
                                   destination.size.width;
            break;
        default:
            destination.origin.x = bounds.origin.x +
                                   (bounds.size.width - destination.size.width) / 2.0;
            break;
    }

    BOOL top = alignment == NSImageAlignTop ||
               alignment == NSImageAlignTopLeft ||
               alignment == NSImageAlignTopRight;
    BOOL bottom = alignment == NSImageAlignBottom ||
                  alignment == NSImageAlignBottomLeft ||
                  alignment == NSImageAlignBottomRight;
    if (top)
        destination.origin.y = flipped
            ? bounds.origin.y
            : bounds.origin.y + bounds.size.height - destination.size.height;
    else if (bottom)
        destination.origin.y = flipped
            ? bounds.origin.y + bounds.size.height - destination.size.height
            : bounds.origin.y;
    else
        destination.origin.y = bounds.origin.y +
                               (bounds.size.height - destination.size.height) / 2.0;
    return destination;
}

static double PearsImageViewFrameInset(NSImageFrameStyle frameStyle)
{
    switch (frameStyle) {
        case NSImageFramePhoto:
            return 4.0;
        case NSImageFrameGrayBezel:
        case NSImageFrameGroove:
        case NSImageFrameButton:
            return 2.0;
        case NSImageFrameNone:
            return 0.0;
    }
    return 0.0;
}

@implementation NSImageView

+ (instancetype)imageViewWithImage:(NSImage *)image
{
    NSImageView *view = [[self alloc] initWithFrame:NSZeroRect];
    view.image = image;
    return view;
}

- (NSImage *)image
{
    return objc_getAssociatedObject(self, &PearsImageViewImageKey);
}

- (void)setImage:(NSImage *)image
{
    if (self.image == image)
        return;
    objc_setAssociatedObject(self, &PearsImageViewImageKey, image,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    id cell = PearsImageViewCell(self);
    if ([cell respondsToSelector:@selector(setImage:)])
        ((void (*)(id, SEL, id))objc_msgSend)(cell, @selector(setImage:), image);
    [self invalidateIntrinsicContentSize];
    [self setNeedsLayout:YES];
    [self setNeedsDisplay:YES];
}

- (NSColor *)templateTintColor
{
    return objc_getAssociatedObject(self, &PearsImageViewTemplateTintKey);
}

- (void)setTemplateTintColor:(NSColor *)color
{
    NSColor *current = self.templateTintColor;
    if (current == color || [current isEqual:color])
        return;
    objc_setAssociatedObject(self, &PearsImageViewTemplateTintKey, [color copy],
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsDisplay:YES];
}

- (NSColor *)contentTintColor
{
    return objc_getAssociatedObject(self, &PearsImageViewContentTintKey);
}

- (void)setContentTintColor:(NSColor *)color
{
    NSColor *current = self.contentTintColor;
    if (current == color || [current isEqual:color])
        return;
    objc_setAssociatedObject(self, &PearsImageViewContentTintKey, [color copy],
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    id cell = PearsImageViewCell(self);
    SEL selector = @selector(setContentTintColor:);
    if ([cell respondsToSelector:selector])
        ((void (*)(id, SEL, id))objc_msgSend)(cell, selector, color);
    [self setNeedsDisplay:YES];
}

- (NSImageSymbolConfiguration *)symbolConfiguration
{
    return objc_getAssociatedObject(self, &PearsImageViewSymbolConfigurationKey);
}

- (void)setSymbolConfiguration:(NSImageSymbolConfiguration *)configuration
{
    if (self.symbolConfiguration == configuration ||
        [self.symbolConfiguration isEqual:configuration])
        return;
    objc_setAssociatedObject(self, &PearsImageViewSymbolConfigurationKey,
                             [configuration copy], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    id cell = PearsImageViewCell(self);
    SEL selector = @selector(setSymbolConfiguration:);
    if ([cell respondsToSelector:selector])
        ((void (*)(id, SEL, id))objc_msgSend)(cell, selector, configuration);
    [self setNeedsDisplay:YES];
}

- (long long)preferredImageDynamicRange { return _preferredImageDynamicRange; }
- (void)setPreferredImageDynamicRange:(long long)value
{
    // Tahoe's private range enum is versioned; preserve the ABI value verbatim.
    _preferredImageDynamicRange = value;
    [self setNeedsDisplay:YES];
}

- (NSString *)accessibilityLabel
{
    NSImage *image = self.image;
    if (image.accessibilityDescription.length > 0)
        return image.accessibilityDescription;
    return image.name.length > 0 ? image.name : nil;
}

- (NSString *)accessibilityDescription
{
    NSImage *image = self.image;
    return image.accessibilityDescription ?: image.name;
}

- (unsigned long long)imageAlignment
{
    return PearsImageViewValue(self, &PearsImageViewAlignmentKey);
}

- (void)setImageAlignment:(unsigned long long)alignment
{
    if (alignment > NSImageAlignRight)
        alignment = NSImageAlignCenter;
    if (self.imageAlignment == alignment)
        return;
    PearsSetImageViewValue(self, &PearsImageViewAlignmentKey, alignment);
    PearsImageViewForwardCellValue(self, @selector(setImageAlignment:), alignment);
    [self setNeedsLayout:YES];
    [self setNeedsDisplay:YES];
}

- (unsigned long long)imageScaling
{
    return PearsImageViewValue(self, &PearsImageViewScalingKey);
}

- (void)setImageScaling:(unsigned long long)scaling
{
    if (scaling > NSImageScaleProportionallyUpOrDown)
        scaling = NSImageScaleProportionallyDown;
    if (self.imageScaling == scaling)
        return;
    PearsSetImageViewValue(self, &PearsImageViewScalingKey, scaling);
    PearsImageViewForwardCellValue(self, @selector(setImageScaling:), scaling);
    [self setNeedsLayout:YES];
    [self setNeedsDisplay:YES];
}

- (unsigned long long)imageFrameStyle
{
    return PearsImageViewValue(self, &PearsImageViewFrameStyleKey);
}

- (void)setImageFrameStyle:(unsigned long long)frameStyle
{
    if (frameStyle > NSImageFrameButton)
        frameStyle = NSImageFrameNone;
    if (self.imageFrameStyle == frameStyle)
        return;
    PearsSetImageViewValue(self, &PearsImageViewFrameStyleKey, frameStyle);
    PearsImageViewForwardCellValue(self, @selector(setImageFrameStyle:), frameStyle);
    [self invalidateIntrinsicContentSize];
    [self setNeedsLayout:YES];
    [self setNeedsDisplay:YES];
}

- (NSSize)intrinsicContentSize
{
    NSImage *image = self.image;
    if (image == nil)
        return (NSSize){-1.0, -1.0};

    NSSize size = image.size;
    if (!isfinite(size.width) || !isfinite(size.height) ||
        size.width <= 0.0 || size.height <= 0.0)
        return (NSSize){-1.0, -1.0};

    double inset = PearsImageViewFrameInset(self.imageFrameStyle);
    size.width += inset * 2.0;
    size.height += inset * 2.0;
    return size;
}

- (void)sizeToFit
{
    NSSize size = [self intrinsicContentSize];
    if (size.width >= 0.0 && size.height >= 0.0)
        [self setFrameSize:size];
}

- (struct CGRect)_drawingRectForImage
{
    NSImage *image = self.image;
    if (image == nil)
        return NSZeroRect;
    NSRect bounds = self.bounds;
    NSRect contentBounds = PearsImageViewInsetRect(
        bounds, PearsImageViewFrameInset(self.imageFrameStyle));
    return PearsImageViewDestinationRect(contentBounds, image.size,
                                         self.imageScaling, self.imageAlignment,
                                         self.isFlipped);
}

- (signed char)isEditable
{
    return _ivFlags._editable ? 1 : 0;
}

- (void)setEditable:(signed char)editable
{
    BOOL newValue = editable != 0;
    if (_ivFlags._editable == newValue)
        return;
    _ivFlags._editable = newValue;
    // Tahoe forwards this state to its cell. NSControl owns the cell storage;
    // keep that relationship dynamic so cell-less controls remain supported.
    id cell = PearsImageViewCell(self);
    if ([cell respondsToSelector:@selector(setEditable:)])
        [(NSCell *)cell setEditable:newValue];
    [self setNeedsDisplay:YES];
}

- (signed char)allowsCutCopyPaste
{
    return _ivFlags._allowsCutCopyPaste ? 1 : 0;
}

- (void)setAllowsCutCopyPaste:(signed char)allowsCutCopyPaste
{
    // Tahoe stores this as the bit at _ivFlags bit 29 and masks the incoming
    // ABI char to its low bit rather than treating every nonzero value as YES.
    _ivFlags._allowsCutCopyPaste = ((unsigned char)allowsCutCopyPaste & 1U) != 0;
}

- (signed char)validateMenuItem:(NSMenuItem *)item
{
    SEL action = item.action;
    if (action == @selector(copy:) || action == @selector(cut:) ||
        action == @selector(paste:))
        return self.allowsCutCopyPaste;
    return YES;
}

- (void)copy:(id)sender
{
    (void)sender;
    if (!self.allowsCutCopyPaste)
        return;
    NSImage *image = self.image;
    if (image == nil)
        return;
    NSData *imageData = [image TIFFRepresentation];
    if (imageData == nil)
        return;
    NSPasteboard *pasteboard = [NSPasteboard generalPasteboard];
    if (pasteboard == nil)
        return;
    [pasteboard declareTypes:@[PearsImageViewTIFFPasteboardType] owner:nil];
    [pasteboard setData:imageData forType:PearsImageViewTIFFPasteboardType];
}

- (void)cut:(id)sender
{
    (void)sender;
    if (!self.allowsCutCopyPaste || !self.isEditable || self.image == nil)
        return;
    NSPasteboard *pasteboard = [NSPasteboard generalPasteboard];
    long long previousChangeCount = pasteboard.changeCount;
    [self copy:nil];
    // A successful declaration and data write advances the board generation.
    if (pasteboard.changeCount > previousChangeCount &&
        [pasteboard dataForType:PearsImageViewTIFFPasteboardType] != nil)
        self.image = nil;
}

- (void)paste:(id)sender
{
    (void)sender;
    if (!self.allowsCutCopyPaste || !self.isEditable)
        return;
    NSPasteboard *pasteboard = [NSPasteboard generalPasteboard];
    if (pasteboard == nil ||
        [pasteboard availableTypeFromArray:@[
            PearsImageViewTIFFPasteboardType
        ]] == nil)
        return;
    NSImage *image = [[NSImage alloc] initWithPasteboard:pasteboard];
    if (image != nil)
        self.image = image;
}

- (signed char)animates
{
    return PearsImageViewValue(self, &PearsImageViewAnimatesKey) != 0;
}

- (void)setAnimates:(signed char)animates
{
    BOOL enabled = animates != 0;
    if ((self.animates != 0) == enabled)
        return;
    PearsSetImageViewValue(self, &PearsImageViewAnimatesKey, enabled);
    PearsImageViewForwardCellAnimation(self, enabled);
    if (enabled)
        [self setNeedsDisplay:YES];
}

- (void)setTarget:(id)target
{
    _target = target;
}

- (id)target
{
    return _target;
}

- (void)setAction:(SEL)action
{
    _action = action;
}

- (SEL)action
{
    return _action;
}

- (signed char)_rejectsMultiFileDrops
{
    return _ivFlags._rejectsMultiFileDrops ? 1 : 0;
}

- (void)_setRejectsMultiFileDrops:(signed char)rejects
{
    _ivFlags._rejectsMultiFileDrops = rejects != 0;
}

- (BOOL)wantsUpdateLayer
{
    return self.wantsLayer;
}

- (void)updateLayer
{
    id cell = PearsImageViewCell(self);
    SEL drawSelector = @selector(drawWithFrame:inView:);
    if ([cell respondsToSelector:drawSelector]) {
        ((void (*)(id, SEL, NSRect, id))objc_msgSend)(
            cell, drawSelector, self.bounds, self);
        return;
    }
    [self drawRect:self.bounds];
}

- (id)asynchronousPreparation:(id)preparation
    prepareResultUsingParameters:(id)parameters
{
    (void)preparation;
    (void)parameters;
    NSImage *image = self.image;
    if (image == nil || ![image isValid])
        return nil;
    // Resolve the rep off the display callback; drawing still occurs on the
    // main thread through NSImageView's normal cell/view path.
    return [image bestRepresentationForRect:self.bounds
                                    context:nil hints:nil];
}

- (void)asynchronousPreparationDidChangePreparedResult:(id)result
{
    (void)result;
    [self setNeedsDisplay:YES];
}

- (unsigned long long)draggingEntered:(id)sender
{
    SEL pasteboardSelector = NSSelectorFromString(@"draggingPasteboard");
    SEL maskSelector = NSSelectorFromString(@"draggingSourceOperationMask");
    NSPasteboard *pasteboard = [sender respondsToSelector:pasteboardSelector] ?
        ((id (*)(id, SEL))objc_msgSend)(sender, pasteboardSelector) : nil;
    if (pasteboard == nil)
        return 0;
    NSArray *types = @[@"public.tiff", @"NSTIFFPboardType", @"public.png",
                       @"public.jpeg", @"public.gif", @"public.file-url",
                       @"NSFilenamesPboardType"];
    if ([pasteboard availableTypeFromArray:types] == nil)
        return 0;
    if (_ivFlags._rejectsMultiFileDrops) {
        SEL propertyListSelector = NSSelectorFromString(@"propertyListForType:");
        id fileList = [pasteboard respondsToSelector:propertyListSelector] ?
            ((id (*)(id, SEL, id))objc_msgSend)(pasteboard, propertyListSelector,
                                                @"NSFilenamesPboardType") : nil;
        if ([fileList respondsToSelector:@selector(count)] &&
            ((NSUInteger (*)(id, SEL))objc_msgSend)(fileList,
                                                    @selector(count)) > 1)
            return 0;
    }
    unsigned long long mask = [sender respondsToSelector:maskSelector] ?
        ((unsigned long long (*)(id, SEL))objc_msgSend)(sender, maskSelector) : 0;
    return mask & 15ULL;
}

- (BOOL)performDragOperation:(id)sender
{
    if (!self.isEditable)
        return NO;
    SEL selector = NSSelectorFromString(@"draggingPasteboard");
    NSPasteboard *pasteboard = [sender respondsToSelector:selector] ?
        ((id (*)(id, SEL))objc_msgSend)(sender, selector) : nil;
    if (pasteboard == nil)
        return NO;
    if (_ivFlags._rejectsMultiFileDrops) {
        SEL propertyListSelector = NSSelectorFromString(@"propertyListForType:");
        id fileList = [pasteboard respondsToSelector:propertyListSelector] ?
            ((id (*)(id, SEL, id))objc_msgSend)(pasteboard, propertyListSelector,
                                                @"NSFilenamesPboardType") : nil;
        if ([fileList respondsToSelector:@selector(count)] &&
            ((NSUInteger (*)(id, SEL))objc_msgSend)(fileList,
                                                    @selector(count)) > 1)
            return NO;
    }
    NSImage *image = [[NSImage alloc] initWithPasteboard:pasteboard];
    if (image == nil)
        return NO;
    self.image = image;
    if (_action != NULL) {
        Class applicationClass = NSClassFromString(@"NSApplication");
        SEL sharedApplication = NSSelectorFromString(@"sharedApplication");
        id application = [applicationClass respondsToSelector:sharedApplication] ?
            ((id (*)(id, SEL))objc_msgSend)(applicationClass,
                                             sharedApplication) : nil;
        SEL sendAction = NSSelectorFromString(@"sendAction:to:from:");
        if ([application respondsToSelector:sendAction])
            ((BOOL (*)(id, SEL, SEL, id, id))objc_msgSend)(
                application, sendAction, _action, _target, self);
    }
    return YES;
}

- (unsigned long long)draggingSourceOperationMaskForLocal:(BOOL)local
{
    (void)local;
    // NSDragOperationCopy is bit zero. A view with no image or with cut/copy
    // disabled must not advertise itself as a drag source.
    return self.image != nil && self.allowsCutCopyPaste ? 1ULL : 0ULL;
}

- (void)registerForDrags
{
    SEL selector = NSSelectorFromString(@"registerForDraggedTypes:");
    if ([self respondsToSelector:selector])
        ((void (*)(id, SEL, id))objc_msgSend)(self, selector,
            @[@"public.tiff", @"NSTIFFPboardType", @"public.png",
              @"public.jpeg", @"public.gif", @"public.file-url",
              @"NSFilenamesPboardType"]);
}

- (void)_iconAppearanceConfigurationDidChange:(id)change
{
    (void)change;
    // Frame colors and image representations may depend on the effective
    // appearance, so repaint without changing image geometry or intrinsic size.
    [self setNeedsDisplay:YES];
}

- (void)drawRect:(NSRect)dirtyRect
{
    NSImage *image = self.image;
    NSRect bounds = self.bounds;
    if (!PearsImageViewRectsIntersect(bounds, dirtyRect))
        return;

    NSImageFrameStyle frameStyle = self.imageFrameStyle;
    double frameWidth = PearsImageViewFrameInset(frameStyle);
    if (frameStyle != NSImageFrameNone)
        PearsDrawImageViewFrame(bounds, frameStyle, frameWidth);

    if (image == nil)
        return;
    NSSize imageSize = image.size;
    if (!isfinite(imageSize.width) || !isfinite(imageSize.height) ||
        imageSize.width <= 0.0 || imageSize.height <= 0.0)
        return;

    NSRect destination = [self _drawingRectForImage];
    // Skip image representation work when this update only covers the bezel
    // or another part of the view. Partial overlap remains context-clipped.
    if (!PearsImageViewRectsIntersect(destination, dirtyRect))
        return;
    NSColor *priorTint = image.tintColor;
    NSColor *viewTint = self.templateTintColor ?: self.contentTintColor;
    if (image.template && viewTint != nil)
        image.tintColor = viewTint;
    NSImageSymbolConfiguration *configuration = self.symbolConfiguration;
    if (configuration != nil && [image respondsToSelector:
        @selector(imageWithSymbolConfiguration:)])
        image = [image imageWithSymbolConfiguration:configuration] ?: image;
    [image drawInRect:destination fromRect:NSZeroRect
            operation:NSCompositeSourceOver fraction:1.0];
    if (image.template && viewTint != nil)
        image.tintColor = priorTint;
}

@end
