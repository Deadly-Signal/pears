// SPDX-License-Identifier: MIT
#ifndef PEARS_APPKIT_NSDOCUMENTCONTROLLER_H
#define PEARS_APPKIT_NSDOCUMENTCONTROLLER_H

#import <Foundation/NSObject.h>

@class NSArray;
@class NSDocument;
@class NSURL;
@class NSString;
@class NSSet;
@class NSMenu;
@class NSMutableArray, NSMutableSet, NSMutableDictionary, NSArray, NSLock;
@class NSWindow, NSOperationQueue, NSTouchBar, NSSharingServicePicker, NSMenuItem;
@class _NSDocumentRecentItemsMenuController, NSDocumentControllerSubMenuDelegate;
@class NSDocumentControllerPersistentRestoration;

@interface NSDocumentController : NSObject {
@private
    NSMutableArray *_documents;
    NSArray *_cachedTypeDescriptions;
    _NSDocumentRecentItemsMenuController *_recentItemsController;
    NSLock *_documentOpeningSessionLock;
    NSString *_bundleIdentifierOfSourceAppForDocumentOpeningSession;
    NSMutableSet *_pathsOfDocumentsForCurrentOpeningSession;
    signed char _shouldCreateUI;
    double _autosavingDelay;
    int _cachedUTIUsage;
    NSDocumentControllerSubMenuDelegate *_subMenuDelegate;
    unsigned long long _isAutoreopening;
    NSArray *_autoreopenRecordsBeingReopened;
    NSMutableArray *_autoreopenRecordsForMissingDocuments;
    signed char _hasAutoreopened, _isClosingBeforeSavingDuringTermination;
    signed char _isClosingAfterSavingDuringTermination;
    NSMutableArray *_autoreopenRecordsBeingCollectedDuringTermination;
    signed char _autoreopenRecordsNeedRewritingDuringTermination;
    signed char _isAsyncOpeningOrPrinting;
    id _asyncOpeningOrPrintingWaiter;
    NSArray *_batchedOpenings;
    signed char _batchedOpeningTriedToReopen;
    NSMutableDictionary *_documentOpeningWaitersByURL;
    NSMutableArray *_autoreopenRecordsAlreadyReopenedByTAL;
    NSString *_untitledTypeToCreate;
    NSWindow *_windowThatBecameKeyDuringOpening;
    signed char _appIsBecomingActiveDuringOpening;
    id _appWillBecomeActiveObserver, _windowDidBecomeKeyObserver;
    id _appDidBecomeActiveObserver;
    signed char _appIsResigningActiveDuringOpening;
    id _appWillResignActiveObserver, _windowDidResignKeyObserver;
    id _appDidResignActiveObserver;
    id _mainThreadUnblockingQueue;
    NSMutableArray *_mainThreadUnblockerStack, *_mainThreadBlockingInterrupters;
    NSDocumentControllerPersistentRestoration *_restorationInfo;
    signed char _dontDisplayDuringReopening;
    NSMutableSet *_reservedAutosavingContentsPaths;
    NSDocument *_documentBeingDuplicated;
    NSOperationQueue *_documentCoordinatingQueue, *_documentOpeningQueue;
    NSMutableArray *_documentsStillPreservingVersions;
    NSMutableSet *_openRecentDocumentIDs;
    NSOperationQueue *_openRecentDocumentUpdatingQueue;
    signed char _requestingSecurityScopedURLsFromOpenPanel;
    signed char _shouldInvertImplicitTabbingBehavior, _tabPlusButtonWasClicked;
    NSTouchBar *_newDocumentTouchBar;
    signed char _showNewDocumentTouchBar;
    NSSharingServicePicker *_currentSharingServicePicker;
    NSMenuItem *_selectedSharingServiceMenuItem;
}
- (instancetype)init;
+ (NSDocumentController *)sharedDocumentController;
@property (readonly, copy) NSArray *documents;
@property (readonly) NSDocument *currentDocument;
@property (readonly, copy) NSArray *recentDocumentURLs;
@property (readonly) NSUInteger maximumRecentDocumentCount;
@property (readonly, copy) NSString *currentDirectory;
@property (nonatomic) double autosavingDelay;
@property (readonly) BOOL hasEditedDocuments;
@property (readonly, copy) NSArray *documentClassNames;
- (void)addDocument:(NSDocument *)document;
- (void)removeDocument:(NSDocument *)document;
- (NSDocument *)documentForURL:(NSURL *)url;
- (NSDocument *)documentForWindow:(NSWindow *)window;
- (NSDocument *)documentForFileName:(NSString *)fileName;
- (NSString *)defaultType;
- (void)noteNewRecentDocument:(NSDocument *)document;
- (void)noteNewRecentDocumentURL:(NSURL *)url;
- (void)clearRecentDocuments:(id)sender;
- (BOOL)closeAllDocuments;
- (void)saveAllDocuments:(id)sender;
- (Class)documentClassForType:(NSString *)typeName;
- (NSString *)typeFromFileExtension:(NSString *)extension;
- (NSArray *)fileExtensionsFromType:(NSString *)typeName;
- (NSString *)displayNameForType:(NSString *)typeName;
- (NSDocument *)makeUntitledDocumentOfType:(NSString *)typeName error:(id *)error;
- (NSDocument *)openUntitledDocumentAndDisplay:(BOOL)display error:(id *)error;
- (NSDocument *)openDocumentWithContentsOfURL:(NSURL *)url display:(BOOL)display error:(id *)error;
- (NSDocument *)duplicateDocumentWithContentsOfURL:(NSURL *)url copying:(BOOL)copying displayName:(NSString *)name error:(id *)error;
- (void)closeAllDocumentsWithDelegate:(id)delegate didCloseAllSelector:(SEL)selector contextInfo:(void *)contextInfo;
- (BOOL)reviewUnsavedDocumentsWithAlertTitle:(NSString *)title cancellable:(BOOL)cancellable delegate:(id)delegate didReviewAllSelector:(SEL)selector contextInfo:(void *)contextInfo;
- (void)populateOpenRecentMenu:(NSMenu *)menu;
- (BOOL)validateMenuItem:(id)item;
- (BOOL)validateUserInterfaceItem:(id)item;
- (NSString *)typeForContentsOfURL:(NSURL *)url error:(id *)error;
- (NSDocument *)makeDocumentWithContentsOfURL:(NSURL *)url ofType:(NSString *)typeName error:(id *)error;
- (NSDocument *)makeUntitledDocumentOfType:(NSString *)typeName;
- (NSDocument *)openDocumentWithContentsOfURL:(NSURL *)url display:(BOOL)display;
@end

#endif
