// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSString.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSView.h>

@class NSMutableDictionary;
@protocol NSInspectorBarDelegate
@optional
- (void)inspectorBar:(id)bar didChangeVisible:(BOOL)visible;
- (void)inspectorBar:(id)bar didSelectItem:(id)item;
@end
@protocol NSInspectorBarClient @end
@protocol NSInspectorBarItemController @end

@class NSInspectorBar;
@interface NSInspectorBarItem : NSObject {
@private
    NSString *_identifier;
    NSInspectorBar *_inspectorBar;
    id _controller;
}
+ (instancetype)separatorItem;
- (instancetype)initWithIdentifier:(NSString *)identifier controller:(id)controller;
@property (nonatomic, readonly, copy) NSString *identifier;
@property (nonatomic, readonly, strong) id controller;
@property (nonatomic, readonly, weak) NSInspectorBar *inspectorBar;
@property (nonatomic, readonly, strong) NSView *view;
@property (nonatomic, readonly) BOOL canBeDetached;
@property (nonatomic, readonly) BOOL detachesFirst;
@property (nonatomic, readonly, getter=isRequired) BOOL required;
@property (nonatomic, getter=isVisible) BOOL visible;
- (void)_setInspectorBar:(NSInspectorBar *)bar;
@end

@interface NSInspectorBar : NSObject {
@private
    NSArray *_items;
    NSArray *_defaultItems;
    NSArray *_defaultItemIdentifiers;
    NSMutableDictionary *_itemTable;
    id _defaultController;
    id _delegate;
    id _client;
    NSWindow *_documentWindow;
    NSArray *_identifiers;
    id _viewController;
    struct { unsigned int _visible:1; unsigned int _textViewOwned:1; unsigned int _baselineSeparator:1; unsigned int _reserved:29; } _flags;
    NSView *_inspectorBarView;
    id _textFormattingViewController;
}
+ (id)_sharedSpacerItem;
+ (Class)standardItemControllerClass;
+ (NSArray *)standardTextItemIdentifiers;
- (instancetype)init;
@property (nonatomic, copy) NSArray *defaultItemIdentifiers;
@property (nonatomic, readonly, copy) NSArray *items;
@property (nonatomic, readonly, weak) NSWindow *window;
@property (nonatomic, weak) id delegate;
@property (nonatomic, strong) id client;
@property (nonatomic, getter=isVisible) BOOL visible;
@property (nonatomic) BOOL showsBaselineSeparator;
@property (nonatomic) NSUInteger mode;
@property (nonatomic, readonly, strong) NSInspectorBarItem *selectedItem;
@property (nonatomic, strong) NSView *accessoryView;
- (void)setSelectedItem:(NSInspectorBarItem *)item;
- (BOOL)performKeyEquivalent:(id)event;
- (id)itemForIdentifier:(NSString *)identifier;
- (void)_setWindow:(NSWindow *)window;
- (void)_update;
- (id)convertAttributes:(id)attributes;
- (id)convertFont:(id)font;
- (void)inspectorBarViewDidLoad:(id)view;
@end
