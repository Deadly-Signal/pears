// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>

@class NSSceneHostingView, NSString;
@protocol NSSceneHostingControllerDelegate;

@interface NSSceneHostingController : NSObject {
@private
    NSSceneHostingView *hostingView;
    void *sceneIdentifier;
    id scene;
    id workspace;
    id client;
    void *delegate;
}
@property (nonatomic, readonly) NSSceneHostingView *hostingView;
@property (nonatomic, readonly) NSString *sceneIdentifier;
@property (nonatomic, retain) id scene;
@property (nonatomic, readonly) id workspace;
@property (nonatomic, readonly) id client;
@property (nonatomic, weak) id <NSSceneHostingControllerDelegate> delegate;
+ (BOOL)_wantsScene:(id)scene;
- (id)initWithScene:(id)scene workspace:(id)workspace client:(id)client;
- (void)activate;
- (void)invalidate;
@end

