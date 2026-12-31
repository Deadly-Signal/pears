// SPDX-License-Identifier: MIT
#import <AppKit/NSMediaLibraryBrowserController.h>
#import <AppKit/NSPanel.h>
#import <Foundation/NSValue.h>
#import <objc/runtime.h>

static NSMediaLibraryBrowserController *PearsSharedMediaBrowser;
static char PearsMediaBrowserVisibleKey;
static char PearsMediaBrowserFrameKey;
static char PearsMediaBrowserLibrariesKey;
static char PearsMediaBrowserPanelKey;

@implementation NSMediaLibraryBrowserController
+ (instancetype)sharedMediaLibraryBrowserController
{
    @synchronized(self) {
        if (PearsSharedMediaBrowser == nil) PearsSharedMediaBrowser = [[self alloc] init];
        return PearsSharedMediaBrowser;
    }
}
- (BOOL)isVisible
{
    NSNumber *value = objc_getAssociatedObject(self, &PearsMediaBrowserVisibleKey);
    return value != nil && value.boolValue;
}
- (void)setVisible:(BOOL)value
{
    objc_setAssociatedObject(self, &PearsMediaBrowserVisibleKey, @(value), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    NSWindow *panel = objc_getAssociatedObject(self, &PearsMediaBrowserPanelKey);
    if (value) [panel makeKeyAndOrderFront:nil];
    else [panel orderOut:nil];
}
- (NSRect)frame
{
    NSValue *value = objc_getAssociatedObject(self, &PearsMediaBrowserFrameKey);
    return value == nil ? NSMakeRect(0, 0, 480, 320) : value.rectValue;
}
- (void)setFrame:(NSRect)frame
{
    objc_setAssociatedObject(self, &PearsMediaBrowserFrameKey, [NSValue valueWithRect:frame], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (unsigned long long)mediaLibraries
{
    return [objc_getAssociatedObject(self, &PearsMediaBrowserLibrariesKey) unsignedLongLongValue];
}
- (void)setMediaLibraries:(unsigned long long)value
{
    objc_setAssociatedObject(self, &PearsMediaBrowserLibrariesKey, @(value), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (void)togglePanel:(id)panel
{
    if (panel != nil) objc_setAssociatedObject(self, &PearsMediaBrowserPanelKey, panel, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    self.visible = !self.isVisible;
}
- (void)showPanel:(id)sender
{
    (void)sender;
    // TODO: Build the media-library browser content and connect media-library providers.
    NSWindow *panel = objc_getAssociatedObject(self, &PearsMediaBrowserPanelKey);
    if (panel == nil) {
        panel = [[NSPanel alloc] initWithContentRect:self.frame
                                           styleMask:NSWindowStyleMaskTitled | NSWindowStyleMaskClosable
                                             backing:NSBackingStoreBuffered defer:NO];
        objc_setAssociatedObject(self, &PearsMediaBrowserPanelKey, panel, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    self.visible = YES;
}
@end
