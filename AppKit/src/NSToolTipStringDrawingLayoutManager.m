// SPDX-License-Identifier: MIT
#import <AppKit/NSToolTipStringDrawingLayoutManager.h>

@interface NSAttributedString (NSToolTipMeasurement)
- (CGRect)boundingRectWithSize:(CGSize)size options:(NSInteger)options;
@end

enum {
    NSToolTipDrawingUsesLineFragmentOrigin = 1,
    NSToolTipDrawingUsesFontLeading = 2
};

@implementation NSToolTipStringDrawingLayoutManager
+ (id)sharedToolTipStringDrawingLayoutManager {
    static NSToolTipStringDrawingLayoutManager *manager;
    @synchronized(self) { if (!manager) manager = [[self alloc] init]; }
    return manager;
}
+ (CGSize)sizeForDisplayingAttributedString:(NSAttributedString **)string {
    if (!string || !*string) return CGSizeZero;
    return [self.sharedToolTipStringDrawingLayoutManager _sizeWithSize:CGSizeMake(480.0, CGFLOAT_MAX) attributedString:string];
}
- (id)init {
    self = [super init];
    if (self) _wrappingAttributes = [[NSDictionary alloc] init];
    return self;
}
- (NSDictionary *)wrappingAttributes { return _wrappingAttributes; }
- (NSDictionary *)_wrappingAttributes { return _wrappingAttributes; }
- (CGSize)_sizeWithSize:(CGSize)size attributedString:(NSAttributedString **)string {
    if (!string || !*string) return CGSizeZero;
    if (size.width <= 0.0 || size.height <= 0.0) return CGSizeZero;
    CGRect measured = [*string boundingRectWithSize:size
                                             options:NSToolTipDrawingUsesLineFragmentOrigin |
                                                     NSToolTipDrawingUsesFontLeading];
    if (!isfinite(measured.size.width) || !isfinite(measured.size.height)) return CGSizeZero;
    return CGSizeMake(ceil(MAX(0.0, measured.size.width)),
                      ceil(MAX(0.0, measured.size.height)));
}
@end
