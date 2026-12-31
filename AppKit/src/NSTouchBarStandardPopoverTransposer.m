// SPDX-License-Identifier: MIT
#import <AppKit/NSTouchBarStandardPopoverTransposer.h>
#import <AppKit/NSView.h>
#import <Foundation/NSValue.h>

@implementation NSTouchBarStandardPopoverTransposer
- (instancetype)initWithSourceFrame:(NSRect)sourceFrame destinationContentView:(id)view frame:(NSRect)destinationFrame {
    if ((self = [super initWithSourceFrame:sourceFrame destinationContentView:view frame:destinationFrame])) {
        _srcFrame = sourceFrame; _dstFrame = destinationFrame;
        _contentView = [view isKindOfClass:[NSView class]] ? view : nil;
    }
    return self;
}
- (NSPoint)tranposePoint:(NSPoint)point {
    CGFloat sourceWidth = _srcFrame.size.width;
    CGFloat sourceHeight = _srcFrame.size.height;
    CGFloat xRatio = sourceWidth > 0 ? (point.x - _srcFrame.origin.x) / sourceWidth : 0;
    CGFloat yRatio = sourceHeight > 0 ? (point.y - _srcFrame.origin.y) / sourceHeight : 0;
    return NSMakePoint(_dstFrame.origin.x + xRatio * _dstFrame.size.width,
                       _dstFrame.origin.y + yRatio * _dstFrame.size.height);
}
- (id)transposedTouchFromTouch:(id)touch toLocation:(NSPoint)location
                  prevLocation:(NSPoint)previous phase:(NSUInteger)phase view:(id)view {
    (void)touch; (void)previous; (void)phase; (void)view;
    return [NSValue valueWithPoint:[self tranposePoint:location]];
}
- (void)transposeTouch:(id)touch { (void)touch; }
@end
