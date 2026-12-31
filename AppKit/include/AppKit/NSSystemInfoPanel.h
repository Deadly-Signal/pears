// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
#import <AppKit/NSPanel.h>
@class NSScrollView, NSImageView, NSTextField, NSTextView, NSLayoutConstraint, NSMutableDictionary;
@interface NSSystemInfoPanel : NSObject {
@private
    NSScrollView *creditScrollView;
    NSPanel *infoPanel;
    NSImageView *appIconView;
    NSTextField *appNameField;
    NSTextView *creditView;
    NSTextView *copyrightView;
    NSTextField *copyrightField;
    NSScrollView *copyrightScrollView;
    NSTextField *versionField;
    NSLayoutConstraint *creditScrollViewWidthConstraint;
    NSMutableDictionary *_optionsDictionary;
}
+ (instancetype)sharedInfoPanel;
+ (void)updateOptions:(id)options;
+ (void)updateOptionsWithApplicationIcon:(id)icon;
+ (void)updateOptionsWithApplicationName:(id)name;
+ (void)updateOptionsWithCopyright:(id)copyright;
+ (void)updateOptionsWithCredits:(id)credits;
+ (void)updateOptionsWithMarketingVersion:(id)version;
+ (void)updateOptionsWithVersion:(id)version;
@property (nonatomic, strong) NSPanel *infoPanel;
@property (nonatomic, strong) NSImageView *appIconView;
@property (nonatomic, strong) NSTextField *appNameField;
@property (nonatomic, strong) NSTextField *versionField;
@property (nonatomic, strong) NSTextView *creditView;
@property (nonatomic, strong) NSScrollView *creditScrollView;
@property (nonatomic, strong) NSTextField *copyrightField;
@property (nonatomic, strong) NSScrollView *copyrightScrollView;
@property (nonatomic, strong) NSLayoutConstraint *creditScrollViewWidthConstraint;
@property (nonatomic, strong) NSTextView *copyrightView;
- (void)loadNib;
- (void)unloadNib:(BOOL)unload;
- (void)updateNib;
- (void)showInfoPanel:(id)sender;
- (id)applicationIcon;
- (NSString *)applicationName;
- (id)backgroundImage;
- (id)credits;
- (id)copyright;
- (NSString *)versionString;
- (void)sizeCreditsView;
- (void)sizeCopyrightView;
- (BOOL)textView:(id)view clickedOnLink:(id)link atIndex:(NSUInteger)index;
- (void)windowWillClose:(id)notification;
@end
