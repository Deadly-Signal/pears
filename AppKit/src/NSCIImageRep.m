// SPDX-License-Identifier: MIT
#import <AppKit/NSCIImageRep.h>
#import <objc/message.h>

@implementation NSCIImageRep
+ (instancetype)imageRepWithCIImage:(CIImage *)image
{
    return [[self alloc] initWithCIImage:image];
}
- (instancetype)initWithCIImage:(CIImage *)image
{
    if (image == nil)
        return nil;
    self = [super init];
    if (self != nil) {
        _ciImage = image;
        SEL extentSelector = NSSelectorFromString(@"extent");
        if ([(id)image respondsToSelector:extentSelector]) {
            CGRect extent = ((CGRect (*)(id, SEL))objc_msgSend)(image, extentSelector);
            self.size = NSMakeSize(extent.size.width, extent.size.height);
            self.pixelsWide = (NSInteger)extent.size.width;
            self.pixelsHigh = (NSInteger)extent.size.height;
        }
    }
    return self;
}
- (CIImage *)CIImage
{
    return _ciImage;
}
- (BOOL)draw
{
    // TODO: Render through a compatible CIContext once CoreImage is linked.
    // The image remains available through -CIImage in this build.
    return NO;
}
@end
