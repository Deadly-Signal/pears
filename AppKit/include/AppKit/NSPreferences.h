// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSString.h>
#import <AppKit/NSWindow.h>

@class NSBox, NSMatrix, NSButton, NSMutableArray, NSMutableDictionary, NSLayoutConstraint;
@protocol NSPreferencesModule
@end
@interface NSPreferencesModule : NSObject <NSPreferencesModule> {
@private
    NSView *_preferencesView;
    NSSize _minSize;
    signed char _hasChanges;
    void *_reserved;
}
+ (instancetype)sharedInstance;
@property (nonatomic, strong) NSView *preferencesView;
- (NSSize)minSize;
- (void)setMinSize:(NSSize)size;
- (BOOL)hasChangesPending;
- (BOOL)isResizable;
- (BOOL)moduleCanBeRemoved;
- (BOOL)preferencesWindowShouldClose;
- (NSString *)helpAnchor;
- (NSString *)helpBook;
- (NSString *)preferencesNibName;
- (NSString *)titleForIdentifier:(NSString *)identifier;
- (id)imageForPreferenceNamed:(NSString *)name;
- (NSView *)viewForPreferenceNamed:(NSString *)name;
- (void)willBeDisplayed;
- (void)didChange;
- (void)saveChanges;
- (void)initializeFromDefaults;
- (void)moduleWasInstalled;
- (void)moduleWillBeRemoved;
@end

@interface NSPreferences : NSObject {
@private
    NSWindow *_preferencesPanel;
    NSBox *_preferenceBox;
    NSMatrix *_moduleMatrix;
    NSButton *_okButton, *_cancelButton, *_applyButton;
    NSMutableArray *_preferenceTitles;
    NSMutableArray *_preferenceModules;
    NSMutableDictionary *_masterPreferenceViews;
    NSMutableDictionary *_currentSessionPreferenceViews;
    NSBox *_originalContentView;
    signed char _isModal;
    double _constrainedWidth;
    id _currentModule;
    void *_reserved;
    signed char _needsCentering;
    NSLayoutConstraint *_helpButtonLeadingConstraint;
    NSLayoutConstraint *_helpButtonTopConstraint;
    NSButton *_helpButton;
}
+ (Class)defaultPreferencesClass;
+ (void)setDefaultPreferencesClass:(Class)cls;
+ (instancetype)sharedPreferences;
+ (void)restoreWindowWithIdentifier:(id)identifier state:(id)state completionHandler:(void (^)(NSInteger))handler;
- (instancetype)init;
- (void)addPreferenceNamed:(NSString *)name owner:(id)owner;
- (void)showPreferencesPanel;
- (void)showPreferencesPanelForOwner:(id)owner;
- (NSInteger)showModalPreferencesPanel;
- (NSInteger)showModalPreferencesPanelForOwner:(id)owner;
- (void)ok:(id)sender;
- (void)cancel:(id)sender;
- (void)apply:(id)sender;
- (void)updateConstrainedWidth:(double)width;
- (BOOL)usesButtons;
- (NSString *)windowTitle;
- (BOOL)windowShouldClose:(id)window;
- (void)windowDidResize:(id)window;
- (NSSize)windowWillResize:(id)window toSize:(NSSize)size;
- (void)window:(id)window willEncodeRestorableState:(id)state;
@end
