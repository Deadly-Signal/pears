// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSURL.h>
#import <Foundation/NSString.h>
#import <Foundation/NSGeometry.h>

@class NSPDFPanel;
@interface NSPDFInfo : NSObject <NSCopying, NSCoding> {
@private
    NSURL *_URL;
    NSArray *_tagNames;
    NSInteger _orientation;
    NSSize _paperSize;
    NSMutableDictionary *_attributes;
    signed char _fileExtensionHidden;
}
@property (copy) NSURL *URL;
@property (getter=isFileExtensionHidden) signed char fileExtensionHidden;
@property (copy) NSArray *tagNames;
@property NSInteger orientation;
@property NSSize paperSize;
@property (readonly) NSMutableDictionary *attributes;
@property (readonly, copy) NSString *fileExtension;
@property (readonly) NSPDFPanel *panel;
@end
