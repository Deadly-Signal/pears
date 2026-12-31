// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSOperation.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSString.h>

@class NSSharingServicePicker;

@protocol NSSharingServiceItemSource <NSObject>
- (id)sharingServicePicker:(NSSharingServicePicker *)picker itemForSharingServiceName:(NSString *)name;
- (id)sharingServicePickerPlaceholderItem:(id)item;
@end

@interface NSSharingServiceItemProvider : NSOperation <NSSharingServiceItemSource> {
@private
    id placeholderItem;
    id providedItem;
    NSString *sharingServiceName;
}
- (instancetype)initWithPlaceholderItem:(id)item;
@property (nonatomic, retain) id placeholderItem;
@property (nonatomic, retain) id providedItem;
@property (nonatomic, copy) NSString *sharingServiceName;
@property (nonatomic, readonly, retain) id item;
@property (nonatomic, copy) NSArray *attachmentFileURLs;
@property (nonatomic, retain) id previewImage;
- (id)sharingServicePicker:(NSSharingServicePicker *)picker itemForSharingServiceName:(NSString *)name;
- (id)sharingServicePickerPlaceholderItem:(id)item;
@end
