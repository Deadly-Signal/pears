// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSNotification.h>

@class NSBundle;
@class NSArray;
@class NSMapTable;
@class NSString;
@class NSWindow;

FOUNDATION_EXPORT NSNotificationName const NSContextHelpModeDidActivateNotification;
FOUNDATION_EXPORT NSNotificationName const NSContextHelpModeDidDeactivateNotification;

@interface NSHelpManager : NSObject {
@private
    NSMapTable *_helpMapTable;
    NSMapTable *_keyMapTable;
    NSMapTable *_bundleMapTable;
    NSWindow *_helpWindow;
    NSWindow *_shadowWindow;
    NSWindow *_evtWindow;
    NSBundle *_helpBundle;
}
+ (instancetype)sharedHelpManager;
+ (BOOL)isContextHelpModeActive;
+ (void)setContextHelpModeActive:(BOOL)active;
- (BOOL)registerHelpBook;
- (BOOL)registerBooksInBundle:(NSBundle *)bundle;
- (NSArray *)_registeredHelpBookBundles;
- (void)setContextHelp:(NSString *)help forObject:(id)object;
- (NSString *)contextHelpForObject:(id)object;
- (void)removeContextHelpForObject:(id)object;
// Associates a Help Book anchor with an object for later context-help lookup.
- (void)setHelpAnchor:(NSString *)anchor inBook:(NSString *)book forObject:(id)object;
- (NSString *)helpAnchorForObject:(id)object;
- (NSString *)helpBookForObject:(id)object;
- (NSBundle *)_helpBundleForObject:(id)object;
- (void)showHelp:(id)sender;
- (void)_removeHelpKeyForObject:(id)object;
- (void)_cleanupHelpForQuit;
- (void)openHelpAnchor:(NSString *)anchor inBook:(NSString *)book;
- (void)findString:(NSString *)string inBook:(NSString *)book;
@end
