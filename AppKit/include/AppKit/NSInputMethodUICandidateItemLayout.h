// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
@class NSString;
@class NSDictionary;
@class NSMutableDictionary;

@interface NSInputMethodUICandidateItemLayout : NSObject <NSCopying> {
@private
    NSString *_identifier;
    NSDictionary *_annotationAttributes;
    NSDictionary *_titleAttributes;
    NSMutableDictionary *_cellDictionary;
}
@property (retain, nonatomic) NSMutableDictionary *cellDictionary;
@property (retain) NSString *identifier;
@property (retain) NSDictionary *annotationAttributes;
@property (retain) NSDictionary *titleAttributes;
- (void)clearCache;
- (void)setSizeValue:(id)value candidateItem:(id)item;
- (void)setSizeValue:(id)value key:(id)key;
- (id)sizeValueForCandidateItem:(id)item;
@end
