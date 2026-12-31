// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSView.h>
@class NSSceneHostingController, NSStatusItemHost, NSString;
@interface NSStatusItemAuxiliaryHostingView : NSView {
@private
    NSString *_name;
    NSSceneHostingController *_controller;
    NSStatusItemHost *_statusItemHost;
}
@property (nonatomic, readonly) NSSceneHostingController *controller;
@property (nonatomic, weak, readonly) NSStatusItemHost *statusItemHost;
- (id)_initWithHostingController:(NSSceneHostingController *)controller statusItemHost:(NSStatusItemHost *)host name:(NSString *)name;
- (void)activate;
- (void)invalidate;
@end
