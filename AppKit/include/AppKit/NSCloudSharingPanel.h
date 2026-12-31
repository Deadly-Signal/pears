// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSString.h>

@class NSArray, NSImage, NSViewController, NSURL, NSWindow;

@protocol NSCloudSharingPanelDelegate <NSObject>
@end

@interface NSCloudSharingPanel : NSObject {
@private
    NSURL *_ubiquitousDocumentURL;
    id _delegate;
    NSImage *_thumbnailImage;
    NSString *_helpAnchor;
    NSString *_messageTemplate1;
    NSString *_messageTemplate2;
    NSString *_message3;
    NSString *_message4;
    NSString *_shareButtonLabel;
    signed char _documentHasPassword;
    NSArray *_servicesToCustomize;
}
+ (instancetype)panel;
@property (nonatomic, weak) id<NSCloudSharingPanelDelegate> delegate;
@property (nonatomic, copy) NSString *helpAnchor;
@property (nonatomic, copy) NSString *primaryMessageTemplate;
@property (nonatomic, copy) NSString *primaryMessageTemplateForSharedDocument;
@property (nonatomic, copy) NSString *secondaryMessage;
@property (nonatomic, copy) NSString *secondaryMessageForSharedDocument;
@property (nonatomic, copy) NSString *shareButtonLabel;
@property (nonatomic) signed char documentHasPassword;
@property (nonatomic, copy) NSArray *servicesToCustomize;
@property (nonatomic, copy) NSURL *ubiquitousDocumentURL;
@property (nonatomic, retain) NSImage *thumbnailImage;
@property (nonatomic, retain) NSViewController *shareAccessoryViewController;
@property (nonatomic) BOOL showsPreview;
- (void)beginSheetModalForWindow:(NSWindow *)window completionHandler:(void (^)(long long))handler;
- (void)beginSheetWithCompletionHandler:(void (^)(long long))handler;
@end
