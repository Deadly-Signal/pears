// SPDX-License-Identifier: MIT
#import <AppKit/NSToolTipStringDrawingLayoutManager.h>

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
    // TODO: Use NSLayoutManager line fragments for exact wrapped glyph metrics.
    NSString *text = [*string string];
    double width = MIN(size.width, (double)[text length] * 7.0);
    double lines = MAX(1.0, ceil(((double)[text length] * 7.0) / MAX(size.width, 1.0)));
    return CGSizeMake(ceil(width), ceil(lines * 16.0));
}
@end
