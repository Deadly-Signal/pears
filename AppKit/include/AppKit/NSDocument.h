// SPDX-License-Identifier: MIT
#ifndef PEARS_APPKIT_NSDOCUMENT_H
#define PEARS_APPKIT_NSDOCUMENT_H

#import <Foundation/NSObject.h>

@class NSArray, NSDate, NSError, NSFileWrapper, NSPrintInfo, NSUndoManager;
@class NSString, NSData;
@class NSURL, NSWindow, NSWindowController;
@class _NSDocumentFileAccess, _NSDocumentLifecycleHelper, _NSDocumentActivity;
@class NSOperationQueue, NSFileVersion, NSConditionLock, NSPointerArray;
@class NSSavePanel, NSTimer;

typedef NS_ENUM(NSUInteger, NSDocumentChangeType) {
    NSChangeDone = 0,
    NSChangeUndone = 1,
    NSChangeCleared = 2,
    NSChangeReadOtherContents = 3
};

typedef NS_ENUM(NSUInteger, NSSaveOperationType) {
    NSSaveOperation = 0,
    NSSaveAsOperation = 1,
    NSSaveToOperation = 2,
    NSAutosaveOperation = 3,
    NSAutosaveInPlaceOperation = 4
};

@interface NSDocument : NSObject {
@private
    NSWindow *_window;
    id _windowControllers;
    NSURL *_fileURL;
    NSString *_fileType;
    NSPrintInfo *_printInfo;
    id _displayName;
    id _privateData;
    _NSDocumentFileAccess *_fileAccessBeingPerformed;
    NSUndoManager *_undoManager;
    struct { unsigned int inClose:1; unsigned int hasUndoManager:1; unsigned int knowsTheSourceApp:1; unsigned int reconciledToFileName:1; unsigned int checkingDisplayName:1; unsigned int hasInvalidRestorableState:1; unsigned int hasEverHadInvalidRestorableState:1; unsigned int openedFromAppRequestingAutoDuplication:1; unsigned int documentFileStatePrecludesFileActions:1; unsigned int RESERVED:23; } _docFlags;
    NSString *_savePanelSaveType;
    _NSDocumentLifecycleHelper *_documentLifecycleHelper;
    long long _documentUniquingNumber;
    NSString *_originalDisplayName;
    id _originalParentFolderID;
    NSString *_originalFileName;
    NSDate *_fileModificationDate;
    id _savePanelNameExtensionHidden;
    NSArray *_savePanelTagNames;
    id _activityQueue;
    _NSDocumentActivity *_activityBeingPerformed;
    id _pendingActivities;
    signed char _activityIsContinuing;
    id _fileAccessQueue;
    id _pendingFileAccess;
    id _documentPopoverFileActionQueue;
    NSOperationQueue *_filePresenterQueue;
    NSString *_providerPurposeIdentifier;
    struct { long long generationCount; long long changeCount; } _differenceDueToRecentChanges;
    struct { long long generationCount; long long changeCount; } _differenceSincePreservingPreviousVersion;
    struct { long long generationCount; long long changeCount; } _differenceSinceSaving;
    struct { long long generationCount; long long changeCount; } _differenceSinceAutosaving;
    struct { long long generationCount; long long changeCount; } _differenceDueToDiscardableChanges;
    struct { long long generationCount; long long changeCount; } _differenceDueToExplicitChanges;
    signed char _appearsLocked, _autosavingPossibilityIsChecked, _autosavingSafetyIsChecked, _advisoryAutosavingSafetyIsChecked;
    id _autosavingCheckChangeCounts;
    signed char _autosavingSafetyCheckingIsDisabled, _autosavingCheckingIsDisabledForScripting, _autosavingCheckingIsDisabledForSaving, _automaticDuplicateIsChecked, _needsAutomaticDuplicate;
    id _autosavingCheckWaiter;
    NSPointerArray *_editors;
    signed char _waitingForEditorCommiting;
    id _editorCommittingWaiter;
    signed char _disabledSuddenTermination;
    NSSavePanel *_savePanel;
    NSTimer *_autosavingTimer;
    signed char _isAutosavingBecauseOfTimer, _deferredTimerScheduling, _autosavingIsImplicitlyCancellable;
    NSURL *_autosavedContentsFileURL;
    signed char _autosavingPeriodicallyIsDisabled;
    id _eventMonitor;
    double _firstUnsavedChangeTime, _lastUnsavedChangeTime;
    unsigned long long _fileContentsPreservationReason;
    NSString *_fileContentsComment;
    id _temporaryVersionStorageIdentifier;
    signed char _hasPreservedVersionInTemporaryStorage;
    double _lastPreservationTime;
    NSFileVersion *_versionWithoutRecentChanges;
    signed char _versionWithoutRecentChangesIsNotLastOpened;
    NSFileVersion *_lastOpenedVersion, *_previousSavedVersion;
    signed char _scheduledCleanupOldVersions;
    long long _cleanupOldVersionsDisableCount;
    id _previousSavedVersionLookupQueue;
    signed char _previousSavedVersionIsChecked;
    NSFileVersion *_mostRecentPreservedVersion;
    signed char _updateFileWrapperNamesDuringWriting;
    NSURL *_originalContentsURLDuringWriting;
    NSConditionLock *_userInteractionLock;
    NSFileVersion *_oldVersion;
    NSDocument *_originalDocument;
    signed char _didObserveCurrentContentType, _savingWhileClosing;
    int _autoID;
    signed char _ignoreUndoAndRedoNotifications, _isHandlingConflicts, _conflictHandlingSheetIsUp, _didUpdateAfterReverting;
    unsigned long long _autosaveElsewhereReason;
    NSError *_mostRecentAutosavingError;
    signed char _hasPresentedMostRecentAutosavingError;
    long long _diskFullRecoveryAttempts;
    signed char _isWaitingForWriter;
    NSURL *_newFileURL;
    signed char _didChange, _didBecomeDisconnected, _accommodatedDeletion;
    NSURL *_backupFileURL;
    NSError *_temporaryVersionStorageRequirementError;
    signed char _shouldSkipTemporaryVersionStorageAlert, _userClickedDontSaveInLastRunSavePanel, _isDraft, _isDuplicate, _suppressWindowTitleDisplayNameEmbellishment, _isAutoDuplicate, _isAutoDuplicateFromEmailAttachment;
    NSURL *_originalDocumentURL, *_duplicateDocumentDestinationURL, *_autoDuplicateOriginalDocumentURL;
    signed char _isAutosaveAsDisabled, _readInitialContents;
    NSArray *_nonModalErrors;
    long long _versionsButtonTransactionCount;
    signed char _showAutosaveButton;
    NSArray *_tagNames;
    signed char _suppressSettingFileIsDraft;
    long long _fileURLSandboxExtensionToken;
    id _alternateContents;
    unsigned long long _alternateContentsDisassociationReason, _sharingState;
    id _sharingOwnerNameComponents;
    signed char _forciblyEnableSaveAsShouldRevertOption;
    NSArray *_previewRepresentableActivityItems;
    unsigned int _recentDocumentID;
}

+ (BOOL)autosavesInPlace;
+ (double)autosavingDelay;
+ (NSArray *)readableTypes;
+ (NSArray *)writableTypes;
- (instancetype)init;
- (instancetype)initWithContentsOfURL:(NSURL *)url ofType:(NSString *)typeName;
- (instancetype)initWithContentsOfURL:(NSURL *)url ofType:(NSString *)typeName error:(NSError **)error;
- (instancetype)initWithType:(NSString *)typeName error:(NSError **)error;
- (BOOL)readFromURL:(NSURL *)url ofType:(NSString *)typeName error:(NSError **)error;
- (BOOL)readFromURL:(NSURL *)url ofType:(NSString *)typeName;
- (BOOL)readFromData:(NSData *)data ofType:(NSString *)typeName error:(NSError **)error;
- (BOOL)writeToURL:(NSURL *)url ofType:(NSString *)typeName;
- (BOOL)writeToURL:(NSURL *)url ofType:(NSString *)typeName error:(NSError **)error;
- (NSArray *)writableTypesForSaveOperation:(NSSaveOperationType)operation;
- (void)setWindow:(NSWindow *)window;
- (BOOL)writeToURL:(NSURL *)url ofType:(NSString *)typeName forSaveOperation:(NSSaveOperationType)operation originalContentsURL:(NSURL *)contentsURL error:(NSError **)error;
- (NSData *)dataOfType:(NSString *)typeName error:(NSError **)error;
- (NSFileWrapper *)fileWrapperOfType:(NSString *)typeName error:(NSError **)error;
- (BOOL)readFromFileWrapper:(NSFileWrapper *)wrapper ofType:(NSString *)typeName error:(NSError **)error;
- (BOOL)writeToFileWrapper:(NSFileWrapper *)wrapper ofType:(NSString *)typeName error:(NSError **)error;
@property (copy) NSURL *fileURL;
@property (copy) NSString *fileType;
@property (copy) NSString *displayName;
@property (readonly, copy) NSString *fileName;
@property (copy) NSPrintInfo *printInfo;
@property (retain) NSUndoManager *undoManager;
@property BOOL hasUndoManager;
@property (readonly, getter=isDocumentEdited) BOOL documentEdited;
@property (readonly, getter=isLocked) BOOL locked;
@property (readonly, copy) NSArray *windowControllers;
@property (readonly) NSWindow *windowForSheet;
- (void)addWindowController:(NSWindowController *)controller;
- (void)removeWindowController:(NSWindowController *)controller;
- (void)makeWindowControllers;
- (void)showWindows;
- (void)close;
- (void)closeDocument;
- (BOOL)revertToContentsOfURL:(NSURL *)url ofType:(NSString *)typeName error:(NSError **)error;
- (void)updateChangeCount:(NSDocumentChangeType)change;
- (void)saveDocument:(id)sender;
- (void)saveDocumentAs:(id)sender;
- (void)saveDocumentTo:(id)sender;
- (BOOL)saveToURL:(NSURL *)url ofType:(NSString *)typeName forSaveOperation:(NSSaveOperationType)operation error:(NSError **)error;
- (void)saveToURL:(NSURL *)url ofType:(NSString *)typeName forSaveOperation:(NSSaveOperationType)operation completionHandler:(void (^)(BOOL, NSError *))handler;
- (void)saveDocumentWithDelegate:(id)delegate didSaveSelector:(SEL)selector contextInfo:(void *)contextInfo;
- (void)saveToURL:(NSURL *)url ofType:(NSString *)typeName forSaveOperation:(NSSaveOperationType)operation delegate:(id)delegate didSaveSelector:(SEL)selector contextInfo:(void *)contextInfo;
- (void)autosaveWithImplicitCancellability:(BOOL)cancellable completionHandler:(void (^)(BOOL, NSError *))handler;
- (void)autosaveDocumentWithDelegate:(id)delegate didAutosaveSelector:(SEL)selector contextInfo:(void *)contextInfo;
- (void)scheduleAutosaving;
- (NSError *)willPresentError:(NSError *)error;
@end

#endif
