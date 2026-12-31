// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
#import <Foundation/NSGeometry.h>
@interface NSMediaLibraryBrowserController : NSObject
+ (instancetype)sharedMediaLibraryBrowserController;
@property (nonatomic, getter=isVisible) BOOL visible;
@property (nonatomic) NSRect frame;
@property (nonatomic) unsigned long long mediaLibraries;
- (void)togglePanel:(id)panel;
- (void)showPanel:(id)sender;
@end
