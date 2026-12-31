// SPDX-License-Identifier: MIT
#import <AppKit/NSScrollView.h>
#import <AppKit/NSSystemInfoPanel.h>
#import <AppKit/NSImageView.h>
#import <AppKit/NSTextField.h>
#import <AppKit/NSTextView.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSString.h>
#include <math.h>

static NSSystemInfoPanel *PearsSharedInfoPanel;

@implementation NSSystemInfoPanel
+ (instancetype)sharedInfoPanel
{
    @synchronized(self) {
        if (PearsSharedInfoPanel == nil) PearsSharedInfoPanel = [[self alloc] init];
        return PearsSharedInfoPanel;
    }
}
+ (void)updateOptions:(id)options
{
    NSSystemInfoPanel *panel = [self sharedInfoPanel];
    if (options != nil && [options respondsToSelector:@selector(objectEnumerator)]) {
        NSDictionary *dictionary = options;
        for (id key in dictionary) [panel->_optionsDictionary setObject:dictionary[key] forKey:key];
    }
    [panel updateNib];
}
+ (void)updateOptionsWithApplicationIcon:(id)value { [[self sharedInfoPanel] _setOption:value key:@"ApplicationIcon"]; }
+ (void)updateOptionsWithApplicationName:(id)value { [[self sharedInfoPanel] _setOption:value key:@"ApplicationName"]; }
+ (void)updateOptionsWithCopyright:(id)value { [[self sharedInfoPanel] _setOption:value key:@"Copyright"]; }
+ (void)updateOptionsWithCredits:(id)value { [[self sharedInfoPanel] _setOption:value key:@"Credits"]; }
+ (void)updateOptionsWithMarketingVersion:(id)value { [[self sharedInfoPanel] _setOption:value key:@"MarketingVersion"]; }
+ (void)updateOptionsWithVersion:(id)value { [[self sharedInfoPanel] _setOption:value key:@"Version"]; }
- (instancetype)init
{
    self = [super init];
    if (self != nil) _optionsDictionary = [[NSMutableDictionary alloc] init];
    return self;
}
- (void)_setOption:(id)value key:(NSString *)key
{
    if (value == nil) [_optionsDictionary removeObjectForKey:key];
    else [_optionsDictionary setObject:value forKey:key];
    [self updateNib];
}
- (void)setOptionsDictionary:(id)dictionary
{
    _optionsDictionary = dictionary == nil ? [[NSMutableDictionary alloc] init] : [dictionary mutableCopy];
    [self updateNib];
}
- (id)applicationIcon { return _optionsDictionary[@"ApplicationIcon"]; }
- (NSString *)applicationName { return _optionsDictionary[@"ApplicationName"] ?: @"Application"; }
- (id)backgroundImage { return _optionsDictionary[@"BackgroundImage"]; }
- (id)credits { return _optionsDictionary[@"Credits"]; }
- (id)copyright { return _optionsDictionary[@"Copyright"]; }
- (NSString *)versionString { return _optionsDictionary[@"MarketingVersion"] ?: _optionsDictionary[@"Version"]; }
- (void)loadNib
{
    if (infoPanel == nil)
        infoPanel = [[NSPanel alloc] initWithContentRect:NSMakeRect(0, 0, 420, 300)
                                               styleMask:NSWindowStyleMaskTitled | NSWindowStyleMaskClosable
                                                 backing:NSBackingStoreBuffered defer:NO];
    [self updateNib];
}
- (void)unloadNib:(BOOL)unload
{
    if (unload) {
        [infoPanel orderOut:nil];
        infoPanel = nil;
    }
}
- (void)updateNib
{
    if (appNameField != nil) [appNameField setStringValue:self.applicationName ?: @""];
    if (versionField != nil) [versionField setStringValue:self.versionString ?: @""];
    if (copyrightField != nil) [copyrightField setStringValue:self.copyright ?: @""];
    if (creditView != nil) [creditView setString:self.credits ?: @""];
    if (copyrightView != nil) [copyrightView setString:self.copyright ?: @""];
    if (appIconView != nil) [appIconView setImage:self.applicationIcon];
}
- (void)showInfoPanel:(id)sender
{
    (void)sender;
    [self loadNib];
    [infoPanel makeKeyAndOrderFront:nil];
}
- (void)sizeCreditsView
{
    if (creditView == nil)
        return;
    NSSize measured = creditView.fittingSize;
    NSRect frame = creditView.frame;
    if (isfinite(measured.width) && measured.width > 0.0)
        frame.size.width = measured.width;
    if (isfinite(measured.height) && measured.height > 0.0)
        frame.size.height = measured.height;
    [creditView setFrameSize:frame.size];
    if (creditScrollView != nil) {
        NSView *document = creditScrollView.documentView;
        if (document == creditView)
            [creditScrollView setNeedsLayout:YES];
    }
}
- (void)sizeCopyrightView
{
    if (copyrightView == nil)
        return;
    NSSize measured = copyrightView.fittingSize;
    NSRect frame = copyrightView.frame;
    if (isfinite(measured.width) && measured.width > 0.0)
        frame.size.width = measured.width;
    if (isfinite(measured.height) && measured.height > 0.0)
        frame.size.height = measured.height;
    [copyrightView setFrameSize:frame.size];
    if (copyrightScrollView != nil) {
        NSView *document = copyrightScrollView.documentView;
        if (document == copyrightView)
            [copyrightScrollView setNeedsLayout:YES];
    }
}
- (BOOL)textView:(id)view clickedOnLink:(id)link atIndex:(NSUInteger)index
{
    // No external URL-opening backend is installed; reject link activation
    // rather than claiming a click was handled without performing navigation.
    // TODO: Route link activation through the application workspace backend.
    (void)view;
    (void)link;
    (void)index;
    return NO;
}
- (void)windowWillClose:(id)notification { (void)notification; }
- (NSPanel *)infoPanel { return infoPanel; }
- (void)setInfoPanel:(NSPanel *)panel { infoPanel = panel; }
- (NSImageView *)appIconView { return appIconView; }
- (void)setAppIconView:(NSImageView *)view { appIconView = view; }
- (NSTextField *)appNameField { return appNameField; }
- (void)setAppNameField:(NSTextField *)field { appNameField = field; }
- (NSTextField *)versionField { return versionField; }
- (void)setVersionField:(NSTextField *)field { versionField = field; }
- (NSTextView *)creditView { return creditView; }
- (void)setCreditView:(NSTextView *)view { creditView = view; }
- (NSScrollView *)creditScrollView { return creditScrollView; }
- (void)setCreditScrollView:(NSScrollView *)view { creditScrollView = view; }
- (NSTextField *)copyrightField { return copyrightField; }
- (void)setCopyrightField:(NSTextField *)field { copyrightField = field; }
- (NSScrollView *)copyrightScrollView { return copyrightScrollView; }
- (void)setCopyrightScrollView:(NSScrollView *)view { copyrightScrollView = view; }
- (NSLayoutConstraint *)creditScrollViewWidthConstraint { return creditScrollViewWidthConstraint; }
- (void)setCreditScrollViewWidthConstraint:(NSLayoutConstraint *)constraint { creditScrollViewWidthConstraint = constraint; }
- (NSTextView *)copyrightView { return copyrightView; }
- (void)setCopyrightView:(NSTextView *)view { copyrightView = view; }
@end
