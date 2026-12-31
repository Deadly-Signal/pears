// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>

@class NSArray;
@class NSWindowRestorationArchivingOptions;
@class NSWindowRestorationOptions;

@interface NSWindowRestorationArchive : NSObject <NSSecureCoding, NSCoding> {
@private
    NSArray *records;
}
+ (void)archiveForWindows:(NSArray *)windows
                  options:(NSWindowRestorationArchivingOptions *)options
        completionHandler:(void (^)(NSWindowRestorationArchive *archive))handler;
+ (void)restoreArchive:(NSWindowRestorationArchive *)archive
               options:(NSWindowRestorationOptions *)options
     completionHandler:(void (^)(NSArray *windows))handler;
- (instancetype)initWithRecords:(NSArray *)records;
@end
