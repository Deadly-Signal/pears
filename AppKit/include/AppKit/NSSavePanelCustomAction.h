// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSString.h>

@class NSImage;
@class NSSavePanel;

@interface NSSavePanelCustomAction : NSObject {
@private
    signed char _supportsMultipleItems;
    signed char __propChangeWatcher;
    NSArray *_supportedContentTypes;
    NSString *_identifier;
    NSString *_localizedTitle;
    __weak id _owningPanel;
}
+ (instancetype)actionWithIdentifier:(NSString *)identifier
                       localizedTitle:(NSString *)title;
- (instancetype)initWithIdentifier:(NSString *)identifier
                     localizedTitle:(NSString *)title;
@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, copy) NSString *localizedTitle;
@property (nonatomic, copy) NSArray *supportedContentTypes;
@property (nonatomic) BOOL supportsMultipleItems;
@property (nonatomic, weak) NSSavePanel *owningPanel;
@property (nonatomic, retain) NSImage *image;
@property (nonatomic, copy) void (^handler)(NSArray *URLs);
- (void)performWithURLs:(NSArray *)URLs;
@end
