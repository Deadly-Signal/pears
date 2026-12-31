// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
#import <Foundation/NSCoder.h>
#import <Foundation/NSGeometry.h>
#import <AppKit/NSWindow.h>

@interface NSWindowTemplate : NSObject <NSCoding> {
@private
    NSRect windowRect;
    int windowStyleMask;
    unsigned long long windowBacking;
    NSString *windowTitle;
    id viewClass;
    NSString *windowClass;
    id windowView;
    NSWindow *realObject;
    id extension;
    NSSize minSize;
    unsigned int _wtFlags;
    NSRect screenRect;
    NSString *frameAutosaveName;
    NSSize maxSize, contentMinSize, contentMaxSize;
    unsigned long long windowBackingLocation, windowSharingType;
    signed char autorecalculateContentBorderThicknesses[4];
    double contentBorderThicknesses[4];
    NSString *userInterfaceIdentifier;
    unsigned long long animationBehavior, collectionBehavior;
    signed char isRestorableWasDecodedFromArchive;
    id appearance;
    id _contentViewController;
    NSSize _minFullScreenContentSize, _maxFullScreenContentSize;
    signed char _minFullScreenContentSizeIsSet, _maxFullScreenContentSizeIsSet;
    NSString *_tabbingIdentifier;
    long long _tabbingMode, _toolbarStyle, _titlebarSeparatorStyle;
    long long _contentTitlebarSeparatorStyle, _titleVisibility;
    signed char _titlebarAppearsTransparent;
    long long _level;
    NSString *_subtitle;
}
@property (copy) NSString *title;
@property (copy) NSString *subtitle;
@property (copy) NSString *className;
@property unsigned long long styleMask;
- (NSRect)contentRect;
- (void)setContentRect:(NSRect)rect;
- (NSRect)screenRect;
- (void)setScreenRect:(NSRect)rect;
- (NSWindow *)window;
- (void)setWindow:(NSWindow *)window;
- (NSString *)name;
- (void)setName:(NSString *)name;
- (id)nibInstantiate;
- (Class)windowClassForNibInstantiate;
@end
