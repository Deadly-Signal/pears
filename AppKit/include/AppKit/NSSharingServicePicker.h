// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSGeometry.h>
#import <AppKit/NSSharingService.h>

@class NSArray, NSDictionary, NSMenuItem, NSView;
@class NSSharingServicePicker;

@protocol NSSharingServicePickerDelegate <NSObject>
@optional
- (NSArray *)sharingServicePicker:(NSSharingServicePicker *)picker sharingServicesForItems:(NSArray *)items proposedSharingServices:(NSArray *)services;
- (NSSharingService *)sharingServicePicker:(NSSharingServicePicker *)picker delegateForSharingService:(NSSharingService *)service;
- (void)sharingServicePicker:(NSSharingServicePicker *)picker didChooseSharingService:(NSSharingService *)service;
@end

@interface NSSharingServicePicker : NSObject {
@private
    id _reserved;
    id rolloverMenu;
    id rolloverLayer;
    id innerBorderLayer;
    NSView *owner;
    NSArray *shareServices;
    NSArray *mainServices;
    NSArray *_applicationServices;
    NSArray *_excludedSharingServiceNames;
    NSDictionary *_shareKitInfo;
}
- (instancetype)initWithItems:(NSArray *)items;
@property (nonatomic, weak) id<NSSharingServicePickerDelegate> delegate;
@property (nonatomic, copy) NSArray *applicationServices;
@property (nonatomic, copy) NSArray *excludedSharingServiceNames;
@property (nonatomic, copy) NSDictionary *shareKitInfo;
@property (nonatomic, readonly) NSMenuItem *standardShareMenuItem;
- (void)showRelativeToRect:(NSRect)rect ofView:(NSView *)view preferredEdge:(unsigned long long)edge;
- (void)showPopoverRelativeToRect:(NSRect)rect ofView:(NSView *)view preferredEdge:(unsigned long long)edge completion:(void (^)(void))completion;
- (void)close;
- (void)hide;
- (void)getMenuWithCompletion:(void (^)(id menu))completion;
@end
