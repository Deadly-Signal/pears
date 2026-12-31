// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
#import <Foundation/NSCoder.h>
#import <Foundation/NSURL.h>
#import <Foundation/NSData.h>
@class NSCoder, NSImage;
@interface NSMovie : NSObject <NSCoding> {
@private
    NSData *_data;
    NSURL *_URL;
}
- (instancetype)init;
- (instancetype)initWithURL:(NSURL *)url byReference:(BOOL)byReference;
- (instancetype)initWithData:(NSData *)data;
- (instancetype)initWithMovie:(id)movie;
@property (readonly, copy) NSURL *URL;
@property (readonly, copy) NSData *data;
@property (readonly) NSImage *posterImage;
- (id)QTMovie;
@end
