// SPDX-License-Identifier: MIT
#import <AppKit/NSColorPicker.h>
#import <AppKit/NSColorPanel.h>
#import <AppKit/NSColorList.h>
#import <AppKit/NSView.h>
#import <Foundation/NSMutableArray.h>
#import <objc/runtime.h>

static char NSColorPickerListsKey;

@implementation NSColorPicker
- (instancetype)initWithPickerMask:(unsigned long long)mask colorPanel:(NSColorPanel *)panel
{
    (void)mask;
    self = [super init];
    if (self != nil)
        _colorPanel = panel;
    return self;
}
- (NSColorPanel *)colorPanel { return _colorPanel; }
- (NSImage *)provideNewButtonImage { return nil; }
- (NSString *)buttonToolTip { return _buttonToolTip; }
- (NSString *)_buttonToolTip { return _buttonToolTip; }
- (NSString *)_buttonImageToolTip
{
    // TODO: Resolve the image-backed tooltip metadata used by native pickers.
    return nil;
}
- (void)_setButtonToolTip:(NSString *)toolTip
{
    _buttonToolTip = [toolTip copy];
}
- (void)viewSizeChanged:(id)sender
{
    (void)sender;
    // TODO: Notify custom picker subclasses when the panel view is resized.
}
- (void)alphaControlAddedOrRemoved:(id)sender
{
    (void)sender;
    // TODO: Propagate alpha-control visibility to custom picker subclasses.
}
- (NSSize)minContentSize { return NSMakeSize(220.0, 132.0); }
- (NSView *)provideNewView:(BOOL)initialViewRequest
{
    (void)initialViewRequest;
    return nil;
}
- (void)setMode:(NSInteger)mode { (void)mode; }
- (NSInteger)currentMode { return NSNotFound; }
- (double)_insertionOrder { return 0.0; }
- (void)attachColorList:(NSColorList *)colorList
{
    if (colorList == nil) return;
    NSMutableArray *lists = objc_getAssociatedObject(self, &NSColorPickerListsKey);
    if (lists == nil) {
        lists = [[NSMutableArray alloc] init];
        objc_setAssociatedObject(self, &NSColorPickerListsKey, lists,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (![lists containsObject:colorList]) [lists addObject:colorList];
}
- (void)detachColorList:(NSColorList *)colorList
{
    [(NSMutableArray *)objc_getAssociatedObject(self, &NSColorPickerListsKey)
        removeObject:colorList];
}
@end

