// SPDX-License-Identifier: MIT
#import <AppKit/NSBrowserCell.h>
#import <AppKit/NSImage.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>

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
    NSImage *image = [self _currentImageWithView:nil];
    if (image == nil || bounds.size.width <= 0.0 || bounds.size.height <= 0.0) {
        return (struct CGRect){ { bounds.origin.x, bounds.origin.y }, { 0.0, 0.0 } };
    }

    struct CGSize imageSize = image.size;
    if (imageSize.width <= 0.0 || imageSize.height <= 0.0) {
        return (struct CGRect){ { bounds.origin.x, bounds.origin.y }, { 0.0, 0.0 } };
    }

    // Tahoe's imageRectForBounds: delegates to the shared cell image-rect
    // helper with proportional-down scaling and centered placement.
    double scaleX = bounds.size.width / imageSize.width;
    double scaleY = bounds.size.height / imageSize.height;
    double scale = scaleX < scaleY ? scaleX : scaleY;
    if (scale > 1.0) {
        scale = 1.0;
    }

    double width = imageSize.width * scale;
    double height = imageSize.height * scale;
    return (struct CGRect){
        { bounds.origin.x + (bounds.size.width - width) / 2.0,
          bounds.origin.y + (bounds.size.height - height) / 2.0 },
        { width, height }
    };
}

// TODO: Implement the remaining Tahoe browser drawing and hit-testing paths.

@end
