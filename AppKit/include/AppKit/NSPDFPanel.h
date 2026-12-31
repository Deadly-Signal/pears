// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSString.h>

@class NSViewController;
@class NSPDFInfo;
@interface NSPDFPanel : NSObject {
@private
    NSViewController *_accessoryController;
    NSInteger _options;
    NSString *_defaultFileName;
    id _panel;
    id _private;
}
+ (instancetype)panel;
- (void)beginSheetWithPDFInfo:(NSPDFInfo *)info modalForWindow:(id)window
            completionHandler:(void (^)(NSPDFInfo *info))handler;
@property (retain) NSViewController *accessoryController;
@property NSInteger options;
@property (copy) NSString *defaultButtonTitle;
@property (copy) NSString *cancelButtonTitle;
@property (copy) NSString *defaultFileName;
@end
