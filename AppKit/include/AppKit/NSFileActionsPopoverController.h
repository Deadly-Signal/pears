// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSURL.h>
#import <Foundation/NSDictionary.h>
#import <AppKit/NSPopover.h>

@protocol NSFileActionsPopoverDelegate <NSObject>
@optional
- (void)fileActionsPopoverController:(id)controller didChangeURL:(NSURL *)url;
- (void)fileActionsPopoverControllerDidFinish:(id)controller;
@end

@protocol NSTitlebarPopoverViewControllerDataSource <NSObject>
// TODO: Add private titlebar popover data-source selectors as they are measured.
@end

@protocol NSTitlebarPopoverLocalFileOpsViewControllerDelegate <NSObject>
// TODO: Add private local-file-operations delegate selectors as they are measured.
@end

@class NSTitlebarPopoverLocalFileOpsViewController;

@interface NSFileActionsPopoverController : NSObject <NSTitlebarPopoverViewControllerDataSource, NSTitlebarPopoverLocalFileOpsViewControllerDelegate, NSPopoverDelegate> {
@private
    NSPopover *_popover;
    NSTitlebarPopoverLocalFileOpsViewController *_popoverViewController;
    NSURL *_originalURL;
    signed char _popoverHasWarmedUp;
    __weak id<NSFileActionsPopoverDelegate> _fileActionsDelegate;
}
- (instancetype)initWithFileURL:(NSURL *)url delegate:(id<NSFileActionsPopoverDelegate>)delegate;
@property (weak, nonatomic) id<NSFileActionsPopoverDelegate> fileActionsDelegate;
@property (readonly, nonatomic) NSPopover *popover;
@property (readonly) NSDictionary *initialViewBridgeInfo;
- (void)fileURLIsNow:(NSURL *)url;
- (void)viewControllerDidFinishUp;
- (void)warmUpWithPopoverPresentationBlock:(void (^)(NSPopover *popover))block;
@end
