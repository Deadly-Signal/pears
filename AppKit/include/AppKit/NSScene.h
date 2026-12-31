// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSResponder.h>

@class NSSceneSession, NSSceneConnectionOptions, NSString, NSDictionary, NSArray;
@protocol NSSceneDelegate;

@interface NSScene : NSResponder {
@private
    NSSceneSession *session;
    id <NSSceneDelegate> delegate;
    signed char invalidated;
    id underlyingFBSScene;
}
@property (nonatomic, readonly) NSSceneSession *session;
@property (nonatomic, retain) id <NSSceneDelegate> delegate;
@property (nonatomic, readonly) id _FBSScene;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *role;
@property (nonatomic, copy) NSString *state;
@property (nonatomic, copy) NSDictionary *requestParameters;
+ (NSArray *)activeScenes;
+ (void)requestSceneWithParameters:(NSDictionary *)parameters;
+ (void)disconnectScene:(NSScene *)scene;
+ (id)_sceneForFBSScene:(id)scene;
- (id)initWithSession:(NSSceneSession *)session connectionOptions:(NSSceneConnectionOptions *)options;
@end

