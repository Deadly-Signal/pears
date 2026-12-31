// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSPanel.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSString.h>
#import <Foundation/NSGeometry.h>

@class NSView;
@class NSURL;
@class NSSavePanel;
@class NSError;

@protocol NSOpenSavePanelDelegate <NSObject>
@optional
- (BOOL)panel:(NSSavePanel *)panel shouldEnableURL:(NSURL *)url;
- (BOOL)panel:(NSSavePanel *)panel validateURL:(NSURL *)url error:(NSError **)error;
- (NSString *)panel:(NSSavePanel *)panel
    nameFieldStringValueForEntered:(NSString *)enteredString;
- (void)panel:(NSSavePanel *)panel didFailWithError:(NSError *)error;
@end

@interface NSSavePanel : NSPanel {
@private
    id _nameField;
    id _newFolderButton;
    id _okButton;
    id _cancelButton;
    NSArray *_allowedContentTypes;
    NSDictionary *_preferredExtensions;
    id _currentContentType;
    signed char _showsContentTypes;
    signed char _showsContentTypesExclusive;
    int _extensionHiddenState;
    signed char _observingBridge;
    signed char _attachSandboxExtensionsToFinalURLDone;
    signed char _attachSandboxExtensionsToFinalURLsDone;
    signed char _panelCompleted;
    signed char _nsAppObservers;
    signed char _didPrepareToRun;
    signed char _didBeginServicePanel;
    signed char __shouldSendRunModal;
    signed char _becameAppModalWindow;
    signed char _panelIsNowUseless;
    id _advanceToRunPhaseIfNeededSemaphore;
    id _completionHandler;
    __weak id<NSOpenSavePanelDelegate> _openSaveDelegate;
    NSSavePanel *_retainedSelf;
    NSURL *_finalURL;
    NSArray *_finalURLs;
    long long _runMode;
    NSArray *_customActions;
    NSSize _lastReportedAccessorySize;
}

@property (nonatomic, copy) NSDictionary *contentTypeNames;
@property (nonatomic, readonly, copy) NSString *currentExtension;
@property (nonatomic, retain) id advanceToRunPhaseIfNeededSemaphore;
@property (nonatomic) NSSize lastReportedAccessorySize;
@property (nonatomic, copy) void (^completionHandler)(NSInteger result);
@property (nonatomic, weak) id<NSOpenSavePanelDelegate> openSaveDelegate;
@property (nonatomic, retain) NSSavePanel *retainedSelf;
@property (nonatomic, retain) NSURL *finalURL;
@property (nonatomic, copy) NSArray *finalURLs;
@property (nonatomic) BOOL observingBridge;
@property (nonatomic) BOOL attachSandboxExtensionsToFinalURLDone;
@property (nonatomic) BOOL attachSandboxExtensionsToFinalURLsDone;
@property (nonatomic) long long runMode;
@property (nonatomic) BOOL panelCompleted;
@property (nonatomic) BOOL nsAppObservers;
@property (nonatomic) BOOL didPrepareToRun;
@property (nonatomic) BOOL didBeginServicePanel;
@property (nonatomic) BOOL becameAppModalWindow;
@property (nonatomic) BOOL panelIsNowUseless;
@property (nonatomic, copy) NSArray *customActions;
@property (nonatomic, readonly, copy) NSURL *URL;
@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, copy) NSURL *directoryURL;
@property (nonatomic, copy) NSArray *allowedContentTypes;
@property (nonatomic, copy) NSArray *allowedFileTypes;
@property (nonatomic, copy) NSString *requiredFileType;
@property (nonatomic) BOOL allowsOtherFileTypes;
@property (nonatomic, copy) id currentContentType;
@property (nonatomic, retain) NSView *accessoryView;
@property (nonatomic, weak) id<NSOpenSavePanelDelegate> delegate;
@property (nonatomic, readonly, getter=isExpanded) BOOL expanded;
@property (nonatomic) BOOL canCreateDirectories;
@property (nonatomic) BOOL canSelectHiddenExtension;
@property (nonatomic, getter=isExtensionHidden) BOOL extensionHidden;
@property (nonatomic) BOOL treatsFilePackagesAsDirectories;
@property (nonatomic, copy) NSString *prompt;
@property (nonatomic, copy) NSString *nameFieldLabel;
@property (nonatomic, copy) NSString *nameFieldStringValue;
@property (nonatomic, copy) NSString *message;
@property (nonatomic) BOOL showsHiddenFiles;
@property (nonatomic) BOOL showsTagField;
@property (nonatomic, copy) NSArray *tagNames;
@property (nonatomic) BOOL showsContentTypes;

+ (instancetype)savePanel;
- (NSInteger)runModal;
- (void)beginSheetModalForWindow:(id)window
               completionHandler:(void (^)(NSInteger result))handler;
- (void)ok:(id)sender;
- (void)cancel:(id)sender;
- (void)newFolder:(id)sender;
@end
