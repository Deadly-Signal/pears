// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
@class NSArray, NSDictionary, NSMapTable, NSMutableSet, NSSet, NSString, NSURL, NSWindow;
@class NSAnimation;

@interface _NSQuickAction : NSObject {
@private
    id _presentation;
    NSString *_identifier;
}
- (instancetype)initForPresentation:(id)presentation identifier:(NSString *)identifier;
@property (nonatomic, readonly, copy) NSString *identifier;
@property (nonatomic, readonly) id _presentation;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, copy) NSString *alternateTitle;
@property (nonatomic, readonly, copy) NSURL *_bundleURL;
@property (nonatomic, readonly) long long type;
@property (nonatomic, readonly) signed char canRevealInFinder;
@property (nonatomic, readonly) signed char canMoveToTrash;
@property (nonatomic, readonly) signed char canRevealInShortcuts;
@property (nonatomic, readonly) signed char hasIcon;
@property (nonatomic, readonly) signed char hasColor;
@property (nonatomic, readonly) signed char needsItemSource;
@property (nonatomic, readonly) signed char hasAlternate;
- (void)performWithItemSource:(id)source;
- (void)performWithItemSource:(id)source alternate:(signed char)alternate;
- (signed char)moveToTrashAndReturnError:(id *)error;
- (signed char)revealInFinderAndReturnError:(id *)error;
- (signed char)revealInShortcutsAndReturnError:(id *)error;
- (void)loadIconOnQueue:(id)queue completionHandler:(void (^)(id))handler;
- (void)loadIconOnQueue:(id)queue alternate:(signed char)alternate completionHandler:(void (^)(id))handler;
- (void)loadISIconOnQueue:(id)queue completionHandler:(void (^)(id))handler;
- (void)loadISIconOnQueue:(id)queue alternate:(signed char)alternate completionHandler:(void (^)(id))handler;
- (void)loadTouchBarIconOnQueue:(id)queue completionHandler:(void (^)(id))handler;
- (void)loadColorOnQueue:(id)queue completionHandler:(void (^)(id))handler;
@end

