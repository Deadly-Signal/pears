// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSToolbar.h>
#import <AppKit/NSSharingServicePicker.h>

@protocol NSSharingServicePickerToolbarItemDelegate <NSObject>
@optional
- (void)sharingServicePickerToolbarItem:(id)item didChooseSharingService:(NSSharingService *)service;
@end

@interface NSSharingServicePickerToolbarItem : NSToolbarItem <NSSharingServicePickerDelegate, NSSharingServiceDelegate> {
@private
    signed char _isShowing;
    __weak id<NSSharingServicePickerToolbarItemDelegate> _delegate;
    NSSharingServicePicker *_picker;
    NSSharingServicePicker *_collapsedPicker;
}
@property (nonatomic, retain) NSSharingServicePicker *picker;
@property (nonatomic, retain) NSSharingServicePicker *collapsedPicker;
@property (nonatomic) signed char isShowing;
@property (nonatomic, weak) id<NSSharingServicePickerToolbarItemDelegate> delegate;
- (void)share:(id)sender;
@end
