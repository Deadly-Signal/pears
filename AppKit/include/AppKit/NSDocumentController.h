// SPDX-License-Identifier: MIT
#ifndef PEARS_APPKIT_NSDOCUMENTCONTROLLER_H
#define PEARS_APPKIT_NSDOCUMENTCONTROLLER_H

#import <Foundation/NSObject.h>

@class NSArray;
@class NSDocument;
@class NSURL;
@class NSSet;
@class NSMenu;

@interface NSDocumentController : NSObject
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
- (void)validateMenuItem:(id)item;
@end

#endif
