// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSString.h>
#import <Foundation/NSGeometry.h>

@class NSArray, NSMutableArray, NSDictionary, NSSet, NSNotification, NSImage, NSColor, NSMenuItem, NSToolbar, NSToolbarItem, NSToolbarItemGroup, NSView, NSWindow, NSToolbarConfigPanel, NSToolbarView, NSToolbarItemViewer, _NSToolbarItemAuxiliary, _NSToolbarAuxiliary;

typedef unsigned long long NSToolbarDisplayMode;
typedef unsigned long long NSToolbarSizeMode;

extern NSString * const NSToolbarWillAddItemNotification;
extern NSString * const NSToolbarDidRemoveItemNotification;

@protocol NSToolbarDelegate <NSObject>
@optional
- (NSToolbarItem *)toolbar:(NSToolbar *)toolbar
    itemForItemIdentifier:(NSString *)identifier
    willBeInsertedIntoToolbar:(BOOL)flag;
- (BOOL)toolbar:(NSToolbar *)toolbar
    itemIdentifier:(NSString *)identifier canBeInsertedAtIndex:(NSInteger)index;
- (NSArray *)toolbarAllowedItemIdentifiers:(NSToolbar *)toolbar;
- (NSArray *)toolbarDefaultItemIdentifiers:(NSToolbar *)toolbar;
- (void)toolbarDidRemoveItem:(NSNotification *)notification;
- (NSSet *)toolbarImmovableItemIdentifiers:(NSToolbar *)toolbar;
- (NSArray *)toolbarSelectableItemIdentifiers:(NSToolbar *)toolbar;
- (void)toolbarWillAddItem:(NSNotification *)notification;
@end

// Tahoe's 17 slots, including the opaque flags word, keep the 144-byte ABI.
@interface NSToolbar : NSObject {
@private
    NSString *_toolbarIdentifier;
    __weak id _delegate;
    NSMutableArray *_currentItems;
    NSMutableArray *_currentItemIdentifiers;
    NSSet *_immovableItemIdentifiers;
    NSSet *_centeredItemIdentifiers;
    NSString *_selectedItemIdentifier;
    NSView *_fullScreenAccessoryView;
    void *_metrics;
    NSWindow *_logicalWindow;
    NSToolbarConfigPanel *_configPanel;
    NSToolbarView *_toolbarView;
    long long _syncPostEnabledCount;
    NSString *_autosaveKeyPathUnderObservation;
    long long _transitionsDisabledCount;
    _NSToolbarAuxiliary *_toolbarAux;
    struct __tbFlags {
        unsigned int allowsUserCustomization:1;
        unsigned int allowsDisplayModeCustomization:1;
        unsigned int autosavesUsingIdentifier:1;
        unsigned int initialConfigurationDone:1;
        unsigned int delegateDefaultItemIdentifiers:1;
        unsigned int delegateAllowedItemIdentifiers:1;
        unsigned int delegateItemWithItemIdentifier:1;
        unsigned int delegateImmovableItemIdentifiers:1;
        unsigned int delegateCanBeInsertedAtIndex:1;
        unsigned int delegateNotificationsEnabled:1;
        unsigned int prefersToBeShown:1;
        unsigned int loadItemsImmediately:1;
        unsigned int currentItemsContainsPlaceholder:1;
        unsigned int customizationPanelIsRunning:1;
        unsigned int showsNoContextMenu:1;
        unsigned int currentlyLoadingPlaceholders:1;
        unsigned int delegateItemWithItemIdentifier2:1;
        unsigned int inGlobalWindow:1;
        unsigned int hasOwnedFullscreenViewController:1;
        unsigned int usesServicesItems:1;
        unsigned int keyboardLoopNeedsUpdating:1;
        unsigned int showHideDuringConfigurationChangeDisabled:1;
        unsigned int displayMode:2;
        unsigned int sizeMode:2;
        unsigned int hideWithoutResizingWindowHint:1;
        unsigned int autovalidatesItemsDisabled:1;
        unsigned int inAutovalidation:1;
        unsigned int finishedLoadingRemoteItems:1;
        unsigned int hideBaselineOverride:1;
        unsigned int isPreferenceToolbar:1;
        unsigned int allowsOverflowTransitionsAlways:1;
        unsigned int allowsExternallyPersistedDefaults:1;
        unsigned int alwaysUsesAVPlayerGlassVariant:1;
    } _tbFlags;
}
- (instancetype)initWithIdentifier:(NSString *)identifier;
@property (nonatomic, readonly, copy) NSString *identifier;
@property (nonatomic, weak) id delegate;
@property (nonatomic, readonly, copy) NSArray *items;
@property (nonatomic) signed char allowsUserCustomization;
@property (nonatomic) signed char allowsDisplayModeCustomization;
@property (nonatomic, readonly) signed char customizationPaletteIsRunning;
@property (nonatomic) signed char autosavesConfiguration;
@property (nonatomic, getter=isVisible) signed char visible;
@property (nonatomic) NSToolbarDisplayMode displayMode;
@property (nonatomic) NSToolbarSizeMode sizeMode;
@property (nonatomic, copy) NSArray *itemIdentifiers;
@property (nonatomic, copy) NSString *selectedItemIdentifier;
@property (nonatomic, readonly, copy) NSDictionary *configurationDictionary;
- (NSArray *)visibleItems;
- (NSArray *)_allowedItemIdentifiers;
- (NSArray *)_defaultItems;
- (NSArray *)_selectableItems;
- (void)validateVisibleItems;
- (void)runCustomizationPalette:(id)sender;
- (void)insertItemWithItemIdentifier:(NSString *)identifier atIndex:(long long)index;
- (void)removeItemAtIndex:(long long)index;
- (void)removeItemWithItemIdentifier:(NSString *)identifier;
- (void)saveConfigurationUsingName:(NSString *)name;
- (signed char)setConfigurationUsingName:(NSString *)name;
@end

@interface NSToolbarItem : NSObject {
@private
    __weak NSToolbar *_toolbar;
    __weak NSToolbarItemGroup *_itemGroup;
    NSImage *_image;
    NSString *_title;
    NSString *_itemIdentifier;
    NSString *_label;
    NSString *_paletteLabel;
    NSString *_toolTip;
    NSMenuItem *_menuItemRep;
    long long _tag;
    long long _visibilityCount;
    long long _forcesHiddenItemsVisibleCount;
    NSToolbarItemViewer *_itemViewer;
    NSView *_view;
    NSSize _minSize;
    NSSize _maxSize;
    _NSToolbarItemAuxiliary *_itemAux;
    NSColor *_backgroundTintColor;
    long long _style;
    unsigned long long _itemPosition;
    id _sharedBadge;
    struct __tbiFlags {
        unsigned int viewRespondsToIsEnabled:1;
        unsigned int viewRespondsToSetEnabled:1;
        unsigned int viewRespondsToTag:1;
        unsigned int viewRespondsToSetTag:1;
        unsigned int viewRespondsToAction:1;
        unsigned int viewRespondsToSetAction:1;
        unsigned int viewRespondsToTarget:1;
        unsigned int viewRespondsToSetTarget:1;
        unsigned int viewRespondsToImage:1;
        unsigned int viewRespondsToSetImage:1;
        unsigned int viewRespondsToTitle:1;
        unsigned int viewRespondsToSetTitle:1;
        unsigned int viewRespondsToBordered:1;
        unsigned int viewRespondsToSetBordered:1;
        unsigned int isEnabled:1;
        unsigned int menuHasBeenSet:1;
        unsigned int menuRepIsDefault:1;
        unsigned int viewHasBeenLoaded:1;
        unsigned int drawingForDragImage:1;
        unsigned int isCustomItemType:1;
        unsigned int hasValidatedAutoModeConfiguration:1;
        unsigned int useAutoModeConfiguration:1;
        unsigned int fromBaseLocalizedNib:1;
        unsigned int autovalidationDisabled:1;
        unsigned int tagHasBeenSet:1;
        unsigned int sizeHasBeenSet:1;
        unsigned int stateWasDisabledBeforeSheet:1;
        unsigned int wantsToBeCentered:1;
        unsigned int isMeasuring:1;
        unsigned int ignoresEncodedMinMaxValue:1;
        unsigned int usesStaticMinMaxValues:1;
        unsigned int isNavigational:1;
        unsigned int isValidatingMenuItem:1;
        unsigned int isLoadingRemoteContent:1;
        unsigned int bordered:1;
        unsigned int hidden:1;
        unsigned int hasFullHeightView:1;
        unsigned int borderedHasBeenSet:1;
        unsigned int backgroundStyleIsEmphasized:1;
    } _tbiFlags;
    NSString *__resolvedBadgeText;
    NSColor *__resolvedBadgeBackgroundColor;
    NSColor *__resolvedBadgeForegroundColor;
}
- (instancetype)initWithItemIdentifier:(NSString *)identifier;
@property (nonatomic, readonly, copy) NSString *itemIdentifier;
@property (nonatomic, weak) NSToolbarItemGroup *itemGroup;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *label;
@property (nonatomic, copy) NSString *paletteLabel;
@property (nonatomic, copy) NSString *toolTip;
@property (nonatomic, retain) NSMenuItem *menuFormRepresentation;
@property (nonatomic, retain) NSImage *image;
@property (nonatomic, retain) NSView *view;
@property (nonatomic) long long tag;
@property (nonatomic, weak) id target;
@property (nonatomic) SEL action;
@property (nonatomic, getter=isEnabled) signed char enabled;
@property (nonatomic) signed char autovalidates;
@property (nonatomic, weak, readonly) NSToolbar *toolbar;
@property (nonatomic) NSSize minSize;
@property (nonatomic) NSSize maxSize;
@property (nonatomic) long long visibilityPriority;
@property (nonatomic, getter=isHidden) signed char hidden;
@property (nonatomic, readonly, getter=isVisible) signed char visible;
- (signed char)isSpace;
- (signed char)isTrackingSeparator;
- (signed char)isCollapsed;
- (signed char)isGapItem;
- (signed char)isGroupItem;
- (signed char)_isPartitionItem;
- (signed char)_isCustomItemType;
- (signed char)allowsDuplicatesInToolbar;
- (unsigned long long)itemPosition;
- (void)_setToolbar:(NSToolbar *)toolbar;
- (void)validate;
- (signed char)validateMenuItem:(id)item;
@end

@interface NSToolbarItemGroup : NSToolbarItem
@property (nonatomic, copy) NSArray *subitems;
@property long long controlRepresentation;
@property long long selectionMode;
@property long long selectedIndex;
@end
