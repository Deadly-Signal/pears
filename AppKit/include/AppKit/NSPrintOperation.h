// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSString.h>
#import <Foundation/NSGeometry.h>

@class NSView;
@class NSPrintInfo;
@class NSGraphicsContext;
@class NSPrintPanel;
@class NSPDFPanel;

// Tahoe declares no NSPrintOperation ivars; implementation state is associated.
@interface NSPrintOperation : NSObject
+ (instancetype)currentOperation;
+ (void)setCurrentOperation:(NSPrintOperation *)operation;
+ (instancetype)printOperationWithView:(NSView *)view;
+ (instancetype)printOperationWithView:(NSView *)view printInfo:(NSPrintInfo *)info;
@property (nonatomic, readonly) NSView *view;
@property (nonatomic, copy) NSPrintInfo *printInfo;
@property (nonatomic, readonly) NSGraphicsContext *context;
@property (nonatomic, readonly) NSRange pageRange;
@property (nonatomic, readonly) NSInteger currentPage;
@property (nonatomic, copy) NSString *jobTitle;
@property (nonatomic) BOOL showsPrintPanel;
@property (nonatomic) BOOL showsProgressPanel;
@property (nonatomic) BOOL showPanels;
@property (nonatomic, retain) NSPrintPanel *printPanel;
@property (nonatomic, retain) NSPDFPanel *PDFPanel;
@property (nonatomic) BOOL canSpawnSeparateThread;
@property (nonatomic) NSInteger pageOrder;
@property (nonatomic, readonly, getter=isCopyingOperation) BOOL copyingOperation;
@property (nonatomic, readonly) id error;
- (void)cancelOperation;
- (BOOL)runOperation;
- (void)runOperationModalForWindow:(id)window delegate:(id)delegate
                   didRunSelector:(SEL)selector contextInfo:(void *)contextInfo;
@end
