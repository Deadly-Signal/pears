// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSString.h>

@class LPLinkMetadata, NSItemProvider;

@protocol NSPreviewRepresentableActivityItem <NSObject>
@property (nonatomic, readonly) id representedActivityItem;
@end

@interface NSPreviewRepresentingActivityItem : NSObject <NSPreviewRepresentableActivityItem> {
@private
    id _item;
    NSString *_title;
    NSItemProvider *_imageProvider;
    NSItemProvider *_iconProvider;
    LPLinkMetadata *_linkMetadata;
}
- (instancetype)initWithItem:(id)item title:(NSString *)title image:(id)image icon:(id)icon;
- (instancetype)initWithItem:(id)item title:(NSString *)title imageProvider:(NSItemProvider *)imageProvider iconProvider:(NSItemProvider *)iconProvider;
- (instancetype)initWithItem:(id)item linkMetadata:(LPLinkMetadata *)metadata;
@property (nonatomic, readonly, retain) id item;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, retain) NSItemProvider *imageProvider;
@property (nonatomic, readonly, retain) NSItemProvider *iconProvider;
@property (nonatomic, readonly, retain) LPLinkMetadata *linkMetadata;
@property (nonatomic, readonly, retain) id representedActivityItem;
@end
