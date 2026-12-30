// SPDX-License-Identifier: MIT
#import <AppKit/NSBrowserCell.h>
#import <AppKit/NSImage.h>
#import <AppKit/NSGraphics.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>
#import <AppKit/NSEvent.h>

@protocol PearsBrowserPointConversion
- (NSPoint)convertPoint:(NSPoint)point fromView:(id)view;
@end

static char PearsBrowserAlternateImageKey;
static char PearsBrowserLeafKey;
static char PearsBrowserLoadedKey;
static char PearsBrowserBranchImageKey;
static char PearsBrowserHighlightedBranchImageKey;

@implementation NSBrowserCell

+ (void)initialize
{
    if (self == [NSBrowserCell class]) {
        // Keep class setup side-effect free; image resources can be supplied
        // by the theme layer without changing Tahoe's instance layout.
    }
}

+ (NSImage *)branchImage
{
    return objc_getAssociatedObject(self, &PearsBrowserBranchImageKey);
}

+ (NSImage *)highlightedBranchImage
{
    return objc_getAssociatedObject(self, &PearsBrowserHighlightedBranchImageKey);
}

- (instancetype)init
{
    self = [super init];
    if (self != nil) {
        _branchImageEnabled = 1;
        objc_setAssociatedObject(self, &PearsBrowserLeafKey, @NO,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(self, &PearsBrowserLoadedKey, @NO,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return self;
}

- (instancetype)initTextCell:(NSString *)string
{
    self = [super initTextCell:string];
    if (self != nil) {
        _branchImageEnabled = 1;
        objc_setAssociatedObject(self, &PearsBrowserLeafKey, @NO,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(self, &PearsBrowserLoadedKey, @NO,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return self;
}

- (instancetype)initImageCell:(NSImage *)image
{
    self = [super init];
    if (self != nil) {
        _branchImageEnabled = 1;
        self.image = image;
        objc_setAssociatedObject(self, &PearsBrowserLeafKey, @NO,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(self, &PearsBrowserLoadedKey, @NO,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return self;
}

- (NSImage *)image
{
    return objc_getAssociatedObject(self, @selector(image));
}

- (void)setImage:(NSImage *)image
{
    objc_setAssociatedObject(self, @selector(image), image,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (NSImage *)alternateImage
{
    return objc_getAssociatedObject(self, &PearsBrowserAlternateImageKey);
}

- (void)setAlternateImage:(NSImage *)image
{
    objc_setAssociatedObject(self, &PearsBrowserAlternateImageKey, image,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (signed char)isLeaf
{
    return [objc_getAssociatedObject(self, &PearsBrowserLeafKey) boolValue];
}

- (void)setLeaf:(signed char)leaf
{
    objc_setAssociatedObject(self, &PearsBrowserLeafKey, @(leaf != 0),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (signed char)isLoaded
{
    return [objc_getAssociatedObject(self, &PearsBrowserLoadedKey) boolValue];
}

- (signed char)_isLoaded
{
    return [self isLoaded];
}

- (void)setLoaded:(signed char)loaded
{
    objc_setAssociatedObject(self, &PearsBrowserLoadedKey, @(loaded != 0),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (void)reset
{
    [super setObjectValue:nil];
    [self setLoaded:NO];
}

- (void)set
{
    // Tahoe's implementation sets the cell's on-state and highlighted bit.
    // Use NSCell's public setters so the value remains visible to inherited
    // drawing and accessibility behavior without depending on private flags.
    [self setState:1];
    [self setHighlighted:YES];
}

- (void)drawInteriorWithFrame:(NSRect)frame inView:(id)view
{
    [super drawInteriorWithFrame:frame inView:view];
    NSImage *branchImage = [self _currentBranchImageWithView:view];
    if (self.isLeaf || branchImage == nil)
        return;

    NSRect branchRect = [self _branchImageRectForBounds:frame inView:view];
    if (branchRect.size.width <= 0.0 || branchRect.size.height <= 0.0)
        return;
    // An unloaded branch remains visibly expandable; a loaded branch uses the
    // same theme asset but honors the cell's current highlight/state image.
    [branchImage drawInRect:branchRect
                   fromRect:(NSRect){ { 0.0, 0.0 }, branchImage.size }
                  operation:NSCompositeSourceOver
                   fraction:self.isLoaded ? 1.0 : 0.85];
}

- (NSRect)titleRectForBounds:(NSRect)bounds
{
    return [self _titleReservedRectForBounds:bounds];
}

- (NSImage *)_currentImageWithView:(id)view
{
    (void)view;
    // Tahoe selects the alternate image for NSCell states 1, 3, and 4. Keep
    // the normal image as the fallback when no alternate image was supplied.
    NSInteger state = self.state;
    BOOL usesAlternateImage = state == 1 || state == 3 || state == 4;
    NSImage *alternateImage = usesAlternateImage ? [self alternateImage] : nil;
    return alternateImage != nil ? alternateImage : [self image];
}

- (signed char)_branchImageEnabled
{
    return _branchImageEnabled;
}

- (void)_setBranchImageEnabled:(signed char)enabled
{
    _branchImageEnabled = enabled != 0;
}

- (NSImage *)_currentBranchImageWithView:(id)view
{
    (void)view;
    if (![self isEnabled] || ![self _branchImageEnabled]) {
        return nil;
    }

    // Tahoe's branch-image selector is state-sensitive; highlighted rows use
    // the highlighted class image while ordinary rows use the standard one.
    return self.isHighlighted ? [[self class] highlightedBranchImage]
                              : [[self class] branchImage];
}

- (struct CGRect)imageRectForBounds:(struct CGRect)bounds
{
    return [self _browserCell_imageRectForBounds:bounds];
}

- (struct CGRect)_browserCell_imageRectForBounds:(struct CGRect)bounds
{
    NSImage *image = [self _currentImageWithView:nil];
    if (image == nil || bounds.size.width <= 0.0 || bounds.size.height <= 0.0) {
        return (struct CGRect){ { bounds.origin.x, bounds.origin.y }, { 0.0, 0.0 } };
    }

    struct CGRect imageBounds = [self _imageReservedRectForBounds:bounds];
    if (imageBounds.size.width <= 0.0 || imageBounds.size.height <= 0.0) {
        return (struct CGRect){ imageBounds.origin, { 0.0, 0.0 } };
    }
    struct CGSize imageSize = image.size;
    if (imageSize.width <= 0.0 || imageSize.height <= 0.0) {
        return (struct CGRect){ { bounds.origin.x, bounds.origin.y }, { 0.0, 0.0 } };
    }

    // Tahoe's imageRectForBounds: delegates to the shared cell image-rect
    // helper with proportional-down scaling and centered placement.
    double scaleX = imageBounds.size.width / imageSize.width;
    double scaleY = imageBounds.size.height / imageSize.height;
    double scale = scaleX < scaleY ? scaleX : scaleY;
    if (scale > 1.0) {
        scale = 1.0;
    }

    double width = imageSize.width * scale;
    double height = imageSize.height * scale;
    return (struct CGRect){
        { imageBounds.origin.x + (imageBounds.size.width - width) / 2.0,
          imageBounds.origin.y + (imageBounds.size.height - height) / 2.0 },
        { width, height }
    };
}

- (signed char)_shouldDrawBranchImage
{
    return !self.isLeaf && [self _currentBranchImageWithView:nil] != nil;
}

- (struct CGSize)_branchImageReservedSize
{
    if (![self _shouldDrawBranchImage]) {
        return (struct CGSize){ 0.0, 0.0 };
    }

    NSImage *image = [self _currentBranchImageWithView:nil];
    struct CGSize size = image.size;
    if (size.width < 0.0) size.width = 0.0;
    if (size.height < 0.0) size.height = 0.0;
    return size;
}

- (struct CGRect)_branchImageReservedRectForBounds:(struct CGRect)bounds
                                            inView:(id)view
{
    NSImage *branchImage = [self _currentBranchImageWithView:view];
    if (self.isLeaf || branchImage == nil ||
        bounds.size.width <= 0.0 || bounds.size.height <= 0.0) {
        return (struct CGRect){ bounds.origin, { 0.0, 0.0 } };
    }

    // The reference reserves the branch-image width at the trailing edge.
    // In RTL layouts the trailing edge is the left edge.
    BOOL rightToLeft = view != nil &&
        [(id)view respondsToSelector:@selector(userInterfaceLayoutDirection)] &&
        [(id)view userInterfaceLayoutDirection] == 1;
    struct CGRect slice = { { 0.0, 0.0 }, { 0.0, 0.0 } };
    struct CGRect remainder = bounds;
    NSDivideRect(bounds, &slice, &remainder, branchImage.size.width,
                 rightToLeft ? NSMinXEdge : NSMaxXEdge);
    return slice;
}

- (struct CGRect)_branchImageRectForBounds:(struct CGRect)bounds inView:(id)view
{
    struct CGRect reserved = [self _branchImageReservedRectForBounds:bounds
                                                              inView:view];
    NSImage *image = [self _currentBranchImageWithView:view];
    if (image == nil || reserved.size.width <= 0.0 ||
        reserved.size.height <= 0.0) {
        return (struct CGRect){ reserved.origin, { 0.0, 0.0 } };
    }

    struct CGSize imageSize = image.size;
    if (imageSize.width <= 0.0 || imageSize.height <= 0.0) {
        return (struct CGRect){ reserved.origin, { 0.0, 0.0 } };
    }
    double scaleX = reserved.size.width / imageSize.width;
    double scaleY = reserved.size.height / imageSize.height;
    double scale = scaleX < scaleY ? scaleX : scaleY;
    if (scale > 1.0) scale = 1.0;
    double width = imageSize.width * scale;
    double height = imageSize.height * scale;
    return (struct CGRect){
        { reserved.origin.x + (reserved.size.width - width) / 2.0,
          reserved.origin.y + (reserved.size.height - height) / 2.0 },
        { width, height }
    };
}

- (struct CGRect)_titleReservedRectForBounds:(struct CGRect)bounds
{
    struct CGRect imageSlice = { { 0.0, 0.0 }, { 0.0, 0.0 } };
    NSRect remainder = bounds;
    double imageWidth = self.image.size.width;
    double alternateWidth = self.alternateImage.size.width;
    if (alternateWidth > imageWidth) imageWidth = alternateWidth;
    NSDivideRect(bounds, &imageSlice, &remainder,
                 imageWidth > bounds.size.width ? bounds.size.width : imageWidth,
                 [self userInterfaceLayoutDirection] == 1
                     ? NSMaxXEdge : NSMinXEdge);
    struct CGRect titleRect = remainder;
    struct CGSize branchSize = [self _branchImageReservedSize];
    if (branchSize.width > 0.0) {
        NSRect branchSlice = { { 0.0, 0.0 }, { 0.0, 0.0 } };
        NSRect titleRemainder = titleRect;
        NSDivideRect(titleRect, &branchSlice, &titleRemainder,
                     branchSize.width,
                     [self userInterfaceLayoutDirection] == 1
                         ? NSMinXEdge : NSMaxXEdge);
        titleRect = titleRemainder;
    }
    return titleRect;
}

- (struct CGRect)_imageReservedRectForBounds:(struct CGRect)bounds
{
    struct CGRect reserved = { bounds.origin, { 0.0, 0.0 } };
    if (self.image == nil || bounds.size.width <= 0.0 ||
        bounds.size.height <= 0.0) {
        return reserved;
    }

    BOOL rightToLeft = [self userInterfaceLayoutDirection] == 1;
    double imageWidth = self.image.size.width;
    double alternateWidth = self.alternateImage.size.width;
    if (alternateWidth > imageWidth) imageWidth = alternateWidth;
    NSRect remainder = bounds;
    NSDivideRect(bounds, &reserved, &remainder,
                 imageWidth > bounds.size.width ? bounds.size.width : imageWidth,
                 rightToLeft ? NSMaxXEdge : NSMinXEdge);
    return reserved;
}

- (NSUInteger)hitTestForEvent:(NSEvent *)event
                       inRect:(struct CGRect)rect
                       ofView:(id)view
{
    if (event == nil) {
        return 0;
    }

    NSPoint point = event.locationInWindow;
    if (view != nil &&
        [(id)view respondsToSelector:@selector(convertPoint:fromView:)]) {
        point = [(id<PearsBrowserPointConversion>)view convertPoint:point
                                                            fromView:nil];
    }
    if (!NSMouseInRect(point, rect, NO)) {
        return 0;
    }

    // Tahoe combines NSCell's content-hit bit (1) with the matrix tracking
    // bit (4), when the owning view is an NSMatrix.
    NSUInteger result = 1;
    Class matrixClass = NSClassFromString(@"NSMatrix");
    if (matrixClass != Nil && view != nil && [view isKindOfClass:matrixClass]) {
        result |= 4;
    }

    struct CGRect branchRect = [self _branchImageReservedRectForBounds:rect
                                                                 inView:view];
    if (NSMouseInRect(point, branchRect, NO)) {
        return result;
    }

    struct CGRect imageRect = [self _imageReservedRectForBounds:rect];
    if (NSMouseInRect(point, imageRect, NO)) {
        return result;
    }

    struct CGRect titleRect = [self _titleReservedRectForBounds:rect];
    if (!NSMouseInRect(point, titleRect, NO)) {
        return 0;
    }

    // Text-cell hits use the same content bit; editable/selectable refinements
    // are supplied by NSCell's normal event path.
    return result;
}
@end
