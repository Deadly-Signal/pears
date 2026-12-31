// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
@class NSStatusItem, NSStatusItemHostingView, NSString;
@interface NSStatusItemHost : NSObject {
@private
    id _delegate;
    signed char _seenSceneResume;
    NSString *_debugClientIdentifier;
    id _scene;
    id _workspace;
    int _pid;
    NSString *_bundleIdentifier;
    id _client;
    NSStatusItemHostingView *_hostingView;
    id _hostingViews;
    NSStatusItem *_positioningItem;
    unsigned long long _replicantSerial;
    id _auxiliaryViews;
    signed char _clientRequestsVisibility, _allowsRemoval, _neverClip, _applicationItem, _terminateOnRemoval;
    NSString *_persistentIdentifier;
}
@property signed char clientRequestsVisibility, allowsRemoval, neverClip, terminateOnRemoval, applicationItem;
@property (copy) NSString *persistentIdentifier;
@property (nonatomic, readonly) signed char invalid;
@property (nonatomic, readonly) id scene;
@property (nonatomic, readonly) int pid;
@property (nonatomic, readonly) NSString *bundleIdentifier;
@property (nonatomic, readonly, weak) id delegate;
@property (nonatomic, readonly) NSStatusItemHostingView *itemView;
@property (nonatomic, retain) NSStatusItem *positioningItem;
+ (signed char)_wantsScene:(id)scene;
+ (id)allHosts;
- (id)_initWithScene:(id)scene workspace:(id)workspace client:(id)client;
- (void)activateWithDelegate:(id)delegate;
- (void)requestVisibility:(signed char)visibility completionHandler:(id)handler;
- (void)requestVisibility:(signed char)visibility isTemporary:(signed char)temporary completionHandler:(id)handler;
- (id)createActiveReplicantView;
- (id)createStatusItem;
- (void)dismissDropDownContent;
- (void)presentDropDownContent;
@end
