// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>

@protocol NSApplicationSceneHandler;

@interface NSApplicationSceneWorkspace : NSObject {
@private
    void *sceneHandlers;
    void *underlyingWorkspace;
    id <NSApplicationSceneHandler> appkitHandler;
    id <NSApplicationSceneHandler> uikitHandler;
    id callOutQueue;
}
@property (nonatomic, readonly) id workspace;
@property (nonatomic, retain) id <NSApplicationSceneHandler> appkitHandler;
@property (nonatomic, retain) id <NSApplicationSceneHandler> uikitHandler;
@property (nonatomic, retain) id callOutQueue;
+ (id)shared;
- (void)workspace:(id)workspace didCreateScene:(id)scene withTransitionContext:(id)context completion:(id)completion;
- (void)workspace:(id)workspace didReceiveActions:(id)actions;
- (void)workspace:(id)workspace willDestroyScene:(id)scene withTransitionContext:(id)context completion:(id)completion;
@end
