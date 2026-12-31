// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSResponder.h>
#import <AppKit/NSViewController.h>
#import <Foundation/NSString.h>

@class NSWindow;
@class NSDocument;
@class NSArray;
@class NSView;
@class NSWindowControllerMoreIVars;

// Tahoe's public ivar prefix is retained where its field types are known.
@interface NSWindowController : NSResponder {
@private
    NSWindow *_window;
    NSString *_windowNibName;
    NSDocument *_document;
    NSArray *_topLevelObjects;
    __weak id _owner;
    struct __wcFlags {
        unsigned int shouldCloseDocument : 1;
        unsigned int shouldCascade : 1;
        unsigned int isLoadingNib : 1;
        unsigned int nibIsLoaded : 1;
        unsigned int nibNameIsPath : 1;
        unsigned int settingWindowsContentViewController : 1;
        unsigned int didInitWithCoder : 1;
        unsigned int nibIsMakingConnections : 1;
        unsigned int sentWindowWillLoad : 1;
        unsigned int RESERVED : 23;
    } _wcFlags;
    NSString *_frameAutosaveName;
    NSWindowControllerMoreIVars *_moreVars;
    NSArray *_previewRepresentableActivityItems;
}
+ (instancetype)windowControllerWithContentViewController:(NSViewController *)controller;
- (instancetype)initWithWindow:(NSWindow *)window;
- (instancetype)initWithWindowNibName:(NSString *)windowNibName;
- (instancetype)initWithWindowNibName:(NSString *)windowNibName owner:(id)owner;
- (instancetype)initWithWindowNibPath:(NSString *)windowNibPath owner:(id)owner;
- (void)loadWindow;
- (void)windowWillLoad;
- (void)windowDidLoad;
- (void)showWindow:(id)sender;
- (void)prepareForSegue:(id)segue sender:(id)sender;
- (BOOL)shouldPerformSegueWithIdentifier:(NSString *)identifier sender:(id)sender;
- (void)performSegueWithIdentifier:(NSString *)identifier sender:(id)sender;
- (void)close;
- (void)setDocumentEdited:(BOOL)edited;
- (NSString *)windowTitleForDocumentDisplayName:(NSString *)displayName;
- (void)synchronizeWindowTitleWithDocumentName;
@property (nonatomic, retain) NSWindow *window;
@property (nonatomic, readonly) NSWindow *windowIfLoaded;
@property (nonatomic, readonly, getter=isWindowLoaded) BOOL windowLoaded;
@property (nonatomic, retain) NSViewController *contentViewController;
@property (nonatomic, readonly, copy) NSString *windowNibName;
@property (nonatomic, readonly, copy) NSString *windowNibPath;
@property (nonatomic, readonly, weak) id owner;
@property (nonatomic, copy) NSString *windowFrameAutosaveName;
@property (nonatomic) BOOL shouldCascadeWindows;
@property (nonatomic) BOOL shouldCloseDocument;
@property (nonatomic, retain) NSDocument *document;
@end
