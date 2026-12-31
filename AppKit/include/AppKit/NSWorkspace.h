// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSURL.h>
#import <Foundation/NSError.h>
#import <Foundation/NSNotification.h>

@class NSImage;
@class NSRunningApplication;

@interface NSWorkspace : NSObject {
@private
    NSNotificationCenter *notificationCenter;
}

+ (instancetype)sharedWorkspace;

@property (nonatomic, readonly) BOOL accessibilityDisplayShouldUseGrayscale;
@property (nonatomic, readonly) BOOL accessibilityDisplayShouldShowToolbarButtonShapes;
@property (nonatomic, readonly) BOOL accessibilityDisplayShouldReduceAnimatedImages;
@property (nonatomic, readonly) BOOL accessibilityDisplayShouldReduceHoverReveal;
@property (nonatomic, readonly) BOOL accessibilityDisplayShouldShowWindowTitlebarIcons;
@property (nonatomic, readonly) BOOL accessibilityDisplayShouldIncreaseContrast;
@property (nonatomic, readonly) BOOL accessibilityDisplayShouldDifferentiateWithoutColor;
@property (nonatomic, readonly) BOOL accessibilityDisplayShouldReduceTransparency;
@property (nonatomic, readonly) BOOL accessibilityDisplayShouldReduceMotion;
@property (nonatomic, readonly) BOOL accessibilityDisplayShouldInvertColors;
@property (nonatomic, readonly, getter=isVoiceOverEnabled) BOOL voiceOverEnabled;
@property (nonatomic, readonly, getter=isSwitchControlEnabled) BOOL switchControlEnabled;
@property (nonatomic, readonly) NSImage *_defaultDocumentIcon;
@property (nonatomic, readonly) NSNotificationCenter *notificationCenter;
@property (nonatomic, readonly, copy) NSArray<NSString *> *fileLabels;
@property (nonatomic, readonly, copy) NSArray *fileLabelColors;
@property (nonatomic, readonly) NSRunningApplication *frontmostApplication;
@property (nonatomic, readonly) NSRunningApplication *menuBarOwningApplication;
@property (nonatomic, readonly, copy) NSArray<NSRunningApplication *> *runningApplications;

- (BOOL)openURL:(NSURL *)url;
- (BOOL)openFile:(NSString *)file;
- (BOOL)openFile:(NSString *)file withApplication:(NSString *)application;
- (BOOL)openFile:(NSString *)file withApplication:(NSString *)application
        andArguments:(NSArray<NSString *> *)arguments;
- (BOOL)performFileOperation:(NSString *)operation source:(NSString *)source
                destination:(NSString *)destination files:(NSArray<NSString *> *)files
                        tag:(NSInteger *)tag;
- (void)openURL:(NSURL *)url configuration:(id)configuration
    completionHandler:(void (^)(NSRunningApplication *application,
        NSError *error))handler;
- (id)openURLs:(NSArray<NSURL *> *)urls
    withApplicationAtURL:(NSURL *)applicationURL
    options:(unsigned long long)options configuration:(id)configuration
    error:(NSError **)error;
- (NSImage *)iconForFile:(NSString *)file;
- (NSURL *)URLForApplicationToOpenURL:(NSURL *)url;
- (NSURL *)URLForApplicationToOpenContentType:(id)type;
- (NSURL *)URLForApplicationWithBundleIdentifier:(NSString *)identifier;
- (NSString *)absolutePathForAppBundleWithIdentifier:(NSString *)identifier;
- (NSString *)fullPathForApplication:(NSString *)application;
- (NSArray<NSURL *> *)URLsForApplicationsToOpenURL:(NSURL *)url;
- (NSArray<NSURL *> *)URLsForApplicationsToOpenContentType:(id)type;
- (NSArray<NSURL *> *)URLsForApplicationsWithBundleIdentifier:(NSString *)identifier;
- (void)activateFileViewerSelectingURLs:(NSArray<NSURL *> *)urls;
- (NSArray<NSURL *> *)recycleURLs:(NSArray<NSURL *> *)urls
    resultingURLs:(NSArray<NSURL *> **)resultingURLs error:(NSError **)error;
- (BOOL)emptyTrash;
- (BOOL)selectFile:(NSString *)file inFileViewerRootedAtPath:(NSString *)path;
- (void)noteFileSystemChanged;
- (void)noteFileSystemChanged:(NSString *)path;
- (void)noteUserDefaultsChanged;
@end
