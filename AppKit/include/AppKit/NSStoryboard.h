// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSBundle.h>
#import <Foundation/NSString.h>
#import <Foundation/NSDictionary.h>
#import <AppKit/NSView.h>

@class NSArray;
@class NSViewController;

@interface NSStoryboard : NSObject {
@private
    NSBundle *_bundle;
    NSString *_storyboardFileName;
    NSDictionary *_identifierToNibNameMap;
    NSDictionary *_identifierToExternalStoryboardReferenceMap;
    NSDictionary *_identifierToUUIDMap;
    NSString *_designatedEntryPointIdentifier;
    NSMutableDictionary *_identifierToUINibMap;
    NSString *_mainMenu;
    NSArray *_topLevelObjects;
    NSBundle *_ownerBundle;
}
+ (instancetype)storyboardWithName:(NSString *)name bundle:(NSBundle *)bundle;
+ (instancetype)mainStoryboard;
- (instancetype)initWithName:(NSString *)name bundle:(NSBundle *)bundle;
- (id)instantiateControllerWithIdentifier:(NSString *)identifier;
- (id)instantiateControllerWithIdentifier:(NSString *)identifier creator:(id (^)(NSCoder *coder))creator;
- (id)instantiateInitialController;
- (id)instantiateInitialControllerWithCreator:(id (^)(NSCoder *coder))creator;
- (NSString *)name;
- (NSBundle *)containingBundle;
- (NSBundle *)storyboardBundle;
- (NSString *)storyboardFileName;
- (NSString *)uniqueIDForControllerIdentifier:(NSString *)identifier;
@end

@interface NSStoryboardScene : NSObject {
@private
    id _sceneController;
}
@property (retain, nonatomic) id sceneController;
@end

@interface NSStoryboardSegue : NSObject {
@private
    id _performHandler;
    NSString *_identifier;
    id _sourceController;
    id _destinationController;
    id _prepareHandler;
}
@property (copy) id prepareHandler;
@property (copy) id performHandler;
@property (readonly, copy) NSString *identifier;
@property (readonly) id sourceController;
@property (readonly) id destinationController;
+ (instancetype)segueWithIdentifier:(NSString *)identifier source:(id)source
                        destination:(id)destination performHandler:(void (^)(void))handler;
- (instancetype)initWithIdentifier:(NSString *)identifier source:(id)source
                       destination:(id)destination;
- (void)perform;
@end
