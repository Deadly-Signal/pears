// SPDX-License-Identifier: MIT
#import <AppKit/NSPreferences.h>
#import <AppKit/NSPanel.h>
#import <AppKit/NSBox.h>
#import <AppKit/NSView.h>
#import <AppKit/NSApplication.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSMutableDictionary.h>
#import <objc/message.h>
#import <objc/runtime.h>

static NSPreferences *PearsSharedPreferences;
static Class PearsDefaultPreferencesClass;

@implementation NSPreferences
+ (Class)defaultPreferencesClass { return PearsDefaultPreferencesClass ?: self; }
+ (void)setDefaultPreferencesClass:(Class)cls { PearsDefaultPreferencesClass = cls; }
+ (instancetype)sharedPreferences
{
    @synchronized(self) {
        if (PearsSharedPreferences == nil)
            PearsSharedPreferences = [[[self defaultPreferencesClass] alloc] init];
        return PearsSharedPreferences;
    }
}
- (instancetype)init
{
    self = [super init];
    if (self != nil) {
        _preferenceTitles = [[NSMutableArray alloc] init];
        _preferenceModules = [[NSMutableArray alloc] init];
        _masterPreferenceViews = [[NSMutableDictionary alloc] init];
        _currentSessionPreferenceViews = [[NSMutableDictionary alloc] init];
        _needsCentering = 1;
    }
    return self;
}
- (void)addPreferenceNamed:(NSString *)name owner:(id)owner
{
    if (name == nil || owner == nil) return;
    if ([_preferenceTitles containsObject:name]) return;
    [_preferenceTitles addObject:name];
    [_preferenceModules addObject:owner];
    if ([owner respondsToSelector:@selector(moduleWasInstalled)])
        [owner moduleWasInstalled];
    if (_currentModule == nil) [self _selectModuleOwner:owner];
}
- (void)_selectModuleOwner:(id)owner
{
    if (_currentModule == owner) return;
    if ([_currentModule respondsToSelector:@selector(moduleWillBeRemoved)])
        [_currentModule moduleWillBeRemoved];
    _currentModule = owner;
    if ([owner respondsToSelector:@selector(willBeDisplayed)]) [owner willBeDisplayed];
    id view = [owner respondsToSelector:@selector(preferencesView)] ? [owner preferencesView] : nil;
    if (_preferenceBox != nil && view != nil) {
        SEL setContentView = sel_registerName("setContentView:");
        if ([_preferenceBox respondsToSelector:setContentView])
            ((void (*)(id, SEL, id))objc_msgSend)(_preferenceBox, setContentView, view);
    }
    if (_preferencesPanel != nil && [owner respondsToSelector:@selector(titleForIdentifier:)])
        _preferencesPanel.title = [owner titleForIdentifier:nil] ?: @"Preferences";
}
- (void)showPreferencesPanel { [self showPreferencesPanelForOwner:nil]; }
- (void)showPreferencesPanelForOwner:(id)owner
{
    if (_preferencesPanel == nil) {
        _preferencesPanel = [[NSPanel alloc] initWithContentRect:NSMakeRect(0, 0, 560, 380)
                                                       styleMask:NSWindowStyleMaskTitled | NSWindowStyleMaskClosable
                                                         backing:NSBackingStoreBuffered defer:NO];
        _preferencesPanel.title = @"Preferences";
    }
    if (owner != nil) [self _selectModuleOwner:owner];
    [_preferencesPanel makeKeyAndOrderFront:nil];
}
- (NSInteger)showModalPreferencesPanel { return [self showModalPreferencesPanelForOwner:nil]; }
- (NSInteger)showModalPreferencesPanelForOwner:(id)owner
{
    _isModal = 1;
    [self showPreferencesPanelForOwner:owner];
    NSInteger result = [[NSApplication sharedApplication] runModalForWindow:_preferencesPanel];
    _isModal = 0;
    return result;
}
- (void)ok:(id)sender
{
    (void)sender;
    [self apply:nil];
    if (_isModal)
        [[NSApplication sharedApplication] stopModalWithCode:1];
    [_preferencesPanel close];
}
- (void)cancel:(id)sender
{
    (void)sender;
    if ([_currentModule respondsToSelector:@selector(initializeFromDefaults)])
        [_currentModule initializeFromDefaults];
    if (_isModal)
        [[NSApplication sharedApplication] stopModalWithCode:0];
    [_preferencesPanel close];
}
- (void)apply:(id)sender
{
    (void)sender;
    if ([_currentModule respondsToSelector:@selector(saveChanges)])
        [_currentModule saveChanges];
}
- (void)updateConstrainedWidth:(double)width { _constrainedWidth = width; }
- (BOOL)usesButtons { return YES; }
- (NSString *)windowTitle { return @"Preferences"; }
- (BOOL)windowShouldClose:(id)window
{
    (void)window;
    return ![_currentModule respondsToSelector:@selector(preferencesWindowShouldClose)] ||
           [_currentModule preferencesWindowShouldClose];
}
- (void)windowDidResize:(id)window { (void)window; }
- (NSSize)windowWillResize:(id)window toSize:(NSSize)size
{
    (void)window;
    if (_constrainedWidth > 0.0) size.width = _constrainedWidth;
    return size;
}
- (void)window:(id)window willEncodeRestorableState:(id)state { (void)window; (void)state; }
+ (void)restoreWindowWithIdentifier:(id)identifier state:(id)state completionHandler:(void (^)(NSInteger))handler
{
    (void)identifier;
    (void)state;
    if (handler != nil) handler(0);
}
@end
