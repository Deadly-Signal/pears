// SPDX-License-Identifier: MIT
#import <AppKit/NSStatusItemHost.h>
#import <AppKit/NSStatusItemHostingView.h>
#import <AppKit/NSSceneHostingController.h>
#import <Foundation/NSDictionary.h>
#import <objc/runtime.h>
static char PearsStatusItemHostsKey;
@implementation NSStatusItemHost
+ (signed char)_wantsScene:(id)scene { return scene != nil; }
+ (id)allHosts {
    @synchronized (self) { return objc_getAssociatedObject(self, &PearsStatusItemHostsKey) ?: @[]; }
}
- (id)_initWithScene:(id)scene workspace:(id)workspace client:(id)client {
    if ((self = [super init])) {
        _scene = scene; _workspace = workspace; _client = client;
        _hostingView = [[NSStatusItemHostingView alloc] initWithScene:scene];
        _auxiliaryViews = [NSMutableDictionary new];
    }
    return self;
}
- (void)activateWithDelegate:(id)delegate { _delegate = delegate; [_hostingView activate]; }
- (signed char)invalid { return _scene == nil; }
- (id)scene { return _scene; }
- (int)pid { return _pid; }
- (NSString *)bundleIdentifier { return _bundleIdentifier; }
- (id)delegate { return _delegate; }
- (NSStatusItemHostingView *)itemView { return _hostingView; }
- (NSStatusItem *)positioningItem { return _positioningItem; }
- (void)setPositioningItem:(NSStatusItem *)item { _positioningItem = item; }
- (signed char)clientRequestsVisibility { return _clientRequestsVisibility; }
- (void)setClientRequestsVisibility:(signed char)value { _clientRequestsVisibility = value != 0; }
- (signed char)allowsRemoval { return _allowsRemoval; }
- (void)setAllowsRemoval:(signed char)value { _allowsRemoval = value != 0; }
- (signed char)neverClip { return _neverClip; }
- (void)setNeverClip:(signed char)value { _neverClip = value != 0; }
- (signed char)applicationItem { return _applicationItem; }
- (void)setApplicationItem:(signed char)value { _applicationItem = value != 0; }
- (signed char)terminateOnRemoval { return _terminateOnRemoval; }
- (void)setTerminateOnRemoval:(signed char)value { _terminateOnRemoval = value != 0; }
- (NSString *)persistentIdentifier { return _persistentIdentifier; }
- (void)setPersistentIdentifier:(NSString *)value { if (_persistentIdentifier != value) _persistentIdentifier = [value copy]; }
- (id)createActiveReplicantView { return _hostingView; }
- (id)createStatusItem
{
    // A host does not own status-bar placement; without workspace registration
    // return the configured positioning item rather than inventing a duplicate.
    return _positioningItem;
}
- (void)requestVisibility:(signed char)visibility completionHandler:(id)handler {
    [self requestVisibility:visibility isTemporary:NO completionHandler:handler];
}
- (void)requestVisibility:(signed char)visibility isTemporary:(signed char)temporary completionHandler:(id)handler {
    (void)temporary;
    _clientRequestsVisibility = visibility != 0;
    if (handler != nil) ((void (^)(BOOL))handler)(YES);
}
- (void)presentDropDownContent { }
- (void)dismissDropDownContent { }
- (void)sceneDidInvalidate:(id)scene withContext:(id)context {
    (void)scene; (void)context; [_hostingView invalidate]; _scene = nil;
}
- (void)dealloc { [_hostingView invalidate]; }
@end
