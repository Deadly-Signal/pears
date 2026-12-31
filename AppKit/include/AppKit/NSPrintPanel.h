// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSString.h>

@class NSPrintInfo;
@class NSView;
@class NSViewController;

@interface NSPrintPanel : NSObject {
@private
    NSMutableArray *_accessoryControllers;
    id _printOperation;
    id _previewUpdater;
    NSView *_thumbnailView;
    NSInteger _options;
    NSString *_defaultButtonTitle;
    NSString *_helpAnchor;
    NSString *_jobStyleHint;
    NSPrintInfo *_originalPrintInfo;
    NSPrintInfo *_presentedPrintInfo;
    id _windowController;
}
+ (instancetype)printPanel;
- (NSInteger)runModal;
- (NSInteger)runModalUsingPrintInfo:(NSPrintInfo *)printInfo;
- (NSInteger)runModalWithPrintInfo:(NSPrintInfo *)printInfo;
- (void)beginSheetUsingPrintInfo:(NSPrintInfo *)printInfo
                        onWindow:(id)window
               completionHandler:(id)handler;
- (void)beginSheetWithPrintInfo:(NSPrintInfo *)printInfo
                 modalForWindow:(id)window
                       delegate:(id)delegate
                didEndSelector:(SEL)selector
                    contextInfo:(void *)contextInfo;
@property (readonly, copy) NSArray *accessoryControllers;
@property NSUInteger options;
@property (copy) NSString *title;
@property (copy) NSString *prompt;
@property (copy) NSString *defaultButtonTitle;
@property (copy) NSString *helpLink;
@property (copy) NSString *name;
@property (readonly) NSPrintInfo *printInfo;
- (void)addAccessoryController:(NSViewController *)controller;
- (void)removeAccessoryController:(NSViewController *)controller;
- (void)reload;
@end
