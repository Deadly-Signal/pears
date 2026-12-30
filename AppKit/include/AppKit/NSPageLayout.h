// SPDX-License-Identifier: MIT
#import <Foundation/NSArray.h>

@class NSPrintInfo;
@class NSMutableArray;
@class NSWindowController;

@interface NSPageLayout : NSObject {
@private
    NSMutableArray *_accessoryControllers;
    NSPrintInfo *_originalPrintInfo;
    NSPrintInfo *_presentedPrintInfo;
    NSWindowController *_windowController;
}
+ (instancetype)pageLayout;
@property (readonly, copy) NSArray *accessoryControllers;
@property (readonly) NSPrintInfo *printInfo;
- (long long)runModal;
- (long long)runModalUsingPrintInfo:(NSPrintInfo *)printInfo;
- (long long)runModalWithPrintInfo:(NSPrintInfo *)printInfo;
- (void)setAccessoryView:(id)view;
- (id)accessoryView;
- (void)addAccessoryController:(id)controller;
- (void)removeAccessoryController:(id)controller;
- (void)beginSheetUsingPrintInfo:(NSPrintInfo *)info on:(id)on completionHandler:(id)handler;
- (void)beginSheetUsingPrintInfo:(NSPrintInfo *)info onWindow:(id)window completionHandler:(id)handler;
- (void)beginSheetWithPrintInfo:(NSPrintInfo *)info modalForWindow:(id)window delegate:(id)delegate didEndSelector:(SEL)selector contextInfo:(void *)contextInfo;
- (void)readPrintInfo;
- (void)writePrintInfo;
- (void)convertOldFactor:(float *)oldFactor newFactor:(float *)newFactor;
- (void)_clearPerPanelIvars;
- (void)_setOriginalPrintInfo:(NSPrintInfo *)printInfo;
@end
