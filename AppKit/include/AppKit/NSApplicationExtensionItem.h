// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>

@class NSString, NSArray, CLLocation, NSDictionary, NSMutableDictionary;

@interface NSApplicationExtensionItem : NSObject <NSSecureCoding, NSCopying> {
@private
    NSMutableDictionary *_storageDictionary;
}
@property (copy) NSString *titleText;
@property (copy) NSString *contentText;
@property (copy) NSArray *photoAssets;
@property (copy) NSArray *videoAssets;
@property (copy) NSArray *attachments;
@property (copy) NSArray *links;
@property (copy) CLLocation *location;
@property (copy) NSDictionary *userInfo;
@end

