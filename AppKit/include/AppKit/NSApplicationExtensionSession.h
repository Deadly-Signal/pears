// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>

@class NSString, NSArray, NSProgress, NSError;

@interface NSApplicationExtensionSession : NSObject {
}
@property (readonly) NSString *extensionType;
@property (retain) NSProgress *progress;
@property (readonly) NSArray *inputItems;
- (void)completeSessionReturningItems:(NSArray *)items error:(NSError *)error;
@end

