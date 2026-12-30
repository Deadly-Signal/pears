// SPDX-License-Identifier: MIT
#ifndef PEARS_APPKIT_NSDOCUMENTCONTROLLER_H
#define PEARS_APPKIT_NSDOCUMENTCONTROLLER_H

#import <Foundation/NSObject.h>

@class NSArray;
@class NSDocument;

@interface NSDocumentController : NSObject
- (instancetype)init;
+ (NSDocumentController *)sharedDocumentController;
@property (readonly, copy) NSArray *documents;
@property (readonly) NSDocument *currentDocument;
- (void)addDocument:(NSDocument *)document;
- (void)removeDocument:(NSDocument *)document;
@end

#endif
