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

@interface NSStoryboardSegueTemplate : NSObject <NSCoding> {
@private
    NSString *_identifier;
    NSString *_segueClassName;
    NSStoryboard *_storyboard;
    __weak id _controller;
    NSString *_destinationControllerIdentifier;
    signed char _performOnViewLoad;
    NSString *_destinationControllerCreationSelectorName;
}
@property (retain) NSStoryboard *storyboard;
@property (readonly) NSString *destinationControllerIdentifier;
@property (readonly) NSString *identifier;
@property (weak) id controller;
@property signed char performOnViewLoad;
@property (readonly) NSString *destinationControllerCreationSelectorName;
- (Class)effectiveSegueClass;
- (id)targetController;
- (id)segueWithDestinationViewController:(id)controller;
- (id)newDefaultPerformHandlerForSegue:(id)segue;
- (id)newDefaultPrepareHandlerForSegue:(id)segue;
- (void)perform:(id)sender;
- (void)_perform:(id)sender;
@end

@interface NSStoryboardShowSegueTemplate : NSStoryboardSegueTemplate {
@private NSString *_uniqueControllerIdentifier;
}
@property (readonly, nonatomic) NSString *uniqueControllerIdentifier;
@end
@interface NSStoryboardModalSegueTemplate : NSStoryboardSegueTemplate @end
@interface NSStoryboardPopoverSegueTemplate : NSStoryboardSegueTemplate {
@private
    __weak NSView *_anchorView;
    long long _popoverBehavior;
    unsigned long long _preferredEdge;
    signed char _hasFullSizeContent;
}
@property (weak) NSView *anchorView;
@property long long popoverBehavior;
@property unsigned long long preferredEdge;
@property signed char hasFullSizeContent;
@end
@interface NSStoryboardSheetSegueTemplate : NSStoryboardSegueTemplate @end
@interface NSStoryboardEmbedSegueTemplate : NSStoryboardSegueTemplate {
@private NSView *_containerView;
}
@property (retain) NSView *containerView;
@end
@interface NSStoryboardControllerPlaceholder : NSObject
- (id)initWithCoder:(id)coder;
@end
