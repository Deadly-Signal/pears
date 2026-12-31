// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
@class NSString, NSDocument, NSURL;
@interface NSDocumentTitlebarController : NSObject
@property (nonatomic, retain) NSDocument *document;
@property (nonatomic, copy) NSString *title;
@property (nonatomic) BOOL documentEdited;
@property (nonatomic, retain) NSURL *fileURL;
- (BOOL)newExtension:(NSString *)extension isAppropriateForUTType:(id)type withOldExtension:(NSString *)oldExtension;
@end
