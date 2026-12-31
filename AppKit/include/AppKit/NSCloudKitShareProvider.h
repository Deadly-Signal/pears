// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSArray.h>
#import <Foundation/NSItemProvider.h>

@class CKContainer, CKShare, NSError;

@interface NSCloudKitShareProvider : NSItemProvider
- (instancetype)initWithPreparationHandler:(void (^)(void (^completion)(CKShare *share, CKContainer *container, NSError *error)))handler;
- (instancetype)initWithShare:(CKShare *)share container:(CKContainer *)container;
@property (nonatomic, readonly, retain) CKShare *share;
@property (nonatomic, readonly, retain) CKContainer *container;
- (void)prepareShareWithCompletionHandler:(void (^)(CKShare *share, CKContainer *container, NSError *error))handler;
@end
