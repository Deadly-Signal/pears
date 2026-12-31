// SPDX-License-Identifier: MIT
// Live-state checks for image catalog resolution, layer updates and drops.
#import <AppKit/NSImage.h>
#import <AppKit/NSImageView.h>
#import <AppKit/NSCell.h>
#import <AppKit/NSControl.h>
#import <AppKit/NSPasteboard.h>
#import <objc/runtime.h>
#import <assert.h>

@interface NSImageLiveCell : NSCell
@property (nonatomic, strong) NSImage *observedImage;
@property (nonatomic) unsigned long long alignment;
@property (nonatomic) unsigned long long scaling;
@property (nonatomic) unsigned long long frameStyle;
@property (nonatomic) signed char observedAnimates;
@property (nonatomic) unsigned int draws;
@end

@implementation NSImageLiveCell
- (void)setImage:(NSImage *)image { self.observedImage = image; }
- (NSImage *)image { return self.observedImage; }
- (void)setImageAlignment:(unsigned long long)value { self.alignment = value; }
- (void)setImageScaling:(unsigned long long)value { self.scaling = value; }
- (void)setImageFrameStyle:(unsigned long long)value { self.frameStyle = value; }
- (void)setAnimates:(signed char)value { self.observedAnimates = value; }
- (void)drawWithFrame:(NSRect)frame inView:(id)view
{
    (void)frame;
    (void)view;
    ++_draws;
}
@end

int main(void)
{
    NSImage *image = [[NSImage alloc] initWithSize:NSMakeSize(16.0, 12.0)];
    image.template = YES;
    image.tintColor = [NSColor blueColor];
    [NSImage registerImage:image forName:@"pears-live-image"];
    assert([NSImage imageNamed:@"pears-live-image"] == image);

    NSImageView *view = [[NSImageView alloc]
        initWithFrame:NSMakeRect(0.0, 0.0, 64.0, 48.0)];
    NSImageLiveCell *cell = [[NSImageLiveCell alloc] init];
    Ivar ivar = class_getInstanceVariable([NSControl class], "_cell");
    assert(ivar != NULL);
    object_setIvar(view, ivar, cell);
    view.image = image;
    view.imageAlignment = NSImageAlignTopRight;
    view.imageScaling = NSImageScaleNone;
    view.imageFrameStyle = NSImageFrameGroove;
    view.animates = 1;
    assert(cell.observedImage == image && cell.alignment == NSImageAlignTopRight);
    assert(cell.scaling == NSImageScaleNone &&
           cell.frameStyle == NSImageFrameGroove && cell.observedAnimates);
    assert(view.wantsUpdateLayer);
    [view updateLayer];
    assert(cell.draws == 1);
    [NSImage unregisterImageForName:@"pears-live-image"];
    return 0;
}
