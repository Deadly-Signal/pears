// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSView.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSSet.h>
#import <Foundation/NSString.h>

@class NSButton, NSColor, NSImage, NSSlider, NSViewController, NSCoder, NSMutableDictionary;
@class NSTouchBarCustomizableConfiguration;
@class NSTouchBarItem;

@protocol NSTouchBarDelegate <NSObject>
@optional
- (NSTouchBarItem *)touchBar:(id)touchBar makeItemForIdentifier:(NSString *)identifier;
@end

@protocol NSCandidateListTouchBarItemDelegate <NSObject>
@optional
- (void)candidateListTouchBarItem:(id)item endSelectingCandidateAtIndex:(NSInteger)index;
@end

@protocol NSSharingServicePickerTouchBarItemDelegate <NSObject>
@optional
- (NSArray *)itemsForSharingServicePickerTouchBarItem:(id)item;
@end

FOUNDATION_EXPORT NSString * const NSTouchBarItemIdentifierOtherItemsProxy;

@interface NSTouchBar : NSObject {
@private
    id _configuration;
    NSString *_principalItemIdentifier;
    NSSet *_templateItems;
    __weak id _delegate;
    NSMutableDictionary *_itemCache;
    long long _visibilityCount;
    unsigned int _isBuildingItems:1;
    unsigned int _suppressesLessFocusedTouchBars:1;
    unsigned int _suppressesMoreFocusedTouchBars:1;
    unsigned int _suppressedByLessFocusedTouchBars:1;
    unsigned int _suppressedByMoreFocusedTouchBars:1;
    id _fbReserved;
}
- (instancetype)init;
@property (copy) NSString *customizationIdentifier;
@property (copy) NSArray *customizationAllowedItemIdentifiers;
@property (copy) NSArray *customizationRequiredItemIdentifiers;
@property (copy) NSArray *defaultItemIdentifiers;
@property (readonly, copy) NSArray *itemIdentifiers;
@property (copy) NSString *principalItemIdentifier;
@property (copy) NSString *escapeKeyReplacementItemIdentifier;
@property (retain) id escapeKeyReplacementItem;
@property (copy) NSSet *templateItems;
@property (weak) id<NSTouchBarDelegate> delegate;
@property (readonly, getter=isVisible) BOOL visible;
@property (readonly, copy) NSArray *items;
@property signed char suppressesMoreFocusedBars;
@property signed char suppressesLessFocusedBars;
@property (readonly, getter=isSuppressedByLessFocusedTouchBars) signed char suppressedByLessFocusedTouchBars;
@property (readonly, getter=isSuppressedByMoreFocusedTouchBars) signed char suppressedByMoreFocusedTouchBars;
@property (readonly, copy) NSTouchBarCustomizableConfiguration *configuration;
@property (copy) NSArray *customizationDefaultItemIdentifiers;
@property (copy) NSArray *defaultItems;
@property long long touchBarLayoutDirection;
- (void)setTouchBarLayoutDirection:(long long)direction;
- (void)setItemIdentifiers:(NSArray *)identifiers;
- (void)setDefaultItems:(NSArray *)items;
- (double)minWidthGivenVisualCenterX:(double)x;
+ (instancetype)touchBarWithItems:(NSArray *)items;
+ (instancetype)touchBarWithDelegate:(id<NSTouchBarDelegate>)delegate itemIdentifiers:(NSArray *)identifiers;
+ (instancetype)touchBarWithDelegate:(id<NSTouchBarDelegate>)delegate
             customizationIdentifier:(NSString *)customizationIdentifier
               defaultItemIdentifiers:(NSArray *)identifiers
              allowedItemIdentifiers:(NSArray *)allowedIdentifiers;
+ (instancetype)userDefinedTouchBar;
+ (void)resetUserDefinedTouchBar;
- (void)_resetCustomization;
- (id)itemForIdentifier:(NSString *)identifier;
- (void)addItem:(id)item;
- (void)insertItem:(id)item atIndex:(NSInteger)index;
- (void)removeItemAtIndex:(NSInteger)index;
- (void)removeItem:(id)item;
@end

@interface NSTouchBarItem : NSObject {
@private
    NSString *_identifier;
    float _visibilityPriority;
    long long _visibilityCount;
    signed char _requiresTrueCenterLayout;
}
- (instancetype)initWithIdentifier:(NSString *)identifier;
@property (readonly, copy) NSString *identifier;
@property float visibilityPriority;
@property (readonly) NSView *view;
@property (readonly) NSViewController *viewController;
@property (readonly, copy) NSString *customizationLabel;
@property (readonly, getter=isVisible) BOOL visible;
@property (readonly) NSSize preferredSizeForCustomizationPalette;
- (long long)preferredPopoverTransposerPriority;
- (Class)preferredPopoverTransposerClass;
- (double)preferredZOrder;
- (NSSize)fallbackItemSizeForCustomization;
- (NSSize)_contentClippingSize;
- (BOOL)_requiresTrueCenterLayout;
- (void)_setRequiresTrueCenterLayout:(BOOL)value;
- (unsigned long long)itemPosition;
- (void)setPriority:(float)priority;
- (float)priority;
- (void)_itemViewMinSize:(NSSize *)minSize maxSize:(NSSize *)maxSize;
- (void)_itemViewMinSize:(NSSize *)minSize maxSize:(NSSize *)maxSize preferredSize:(NSSize *)preferredSize;
- (void)_itemViewMinSize:(NSSize *)minSize maxSize:(NSSize *)maxSize preferredSize:(NSSize *)preferredSize stretchesContent:(BOOL)stretchesContent;
- (NSView *)makeViewForCustomization;
- (NSView *)makeViewForCustomizationPalette;
- (NSView *)makeViewForCustomizationPreview;
@end

@interface NSButtonTouchBarItem : NSTouchBarItem {
@private
    NSButton *_button; NSImage *_image; __weak id _target; SEL _action; NSString *_customizationLabel;
}
+ (instancetype)buttonTouchBarItemWithIdentifier:(NSString *)identifier title:(NSString *)title target:(id)target action:(SEL)action;
+ (instancetype)buttonTouchBarItemWithIdentifier:(NSString *)identifier image:(NSImage *)image target:(id)target action:(SEL)action;
+ (instancetype)buttonTouchBarItemWithIdentifier:(NSString *)identifier title:(NSString *)title image:(NSImage *)image target:(id)target action:(SEL)action;
+ (instancetype)systemCloseButtonItemWithTarget:(id)target action:(SEL)action;
@property (copy) NSString *title;
@property (retain) NSImage *image;
@property (copy) NSColor *bezelColor;
@property (weak) id target;
@property SEL action;
@property (getter=isEnabled) BOOL enabled;
@property (copy) NSString *customizationLabel;
@end

@interface NSCandidateListTouchBarItem : NSTouchBarItem {
@private
    id _candidateViewController; NSString *_customizationLabel; NSViewController *_inputContextViewController;
    struct { unsigned int _allowsIM:1; unsigned int _collapsed:1; unsigned int _isTextCompletionItem:1; unsigned int _reserved:29; } _clfbiFlags;
}
@property (readonly) id candidateListViewController;
@property (weak) NSView *client;
@property (weak) id<NSCandidateListTouchBarItemDelegate> delegate;
@property (getter=isCollapsed) BOOL collapsed;
@property BOOL allowsCollapsing;
@property (readonly, getter=isCandidateListVisible) BOOL candidateListVisible;
@property BOOL allowsTextInputContextCandidates;
@property (copy) id attributedStringForCandidate;
@property (readonly, copy) NSArray *candidates;
@property (copy) NSString *customizationLabel;
- (void)setCandidates:(NSArray *)candidates forSelectedRange:(NSRange)range inString:(NSString *)string;
@end

@interface NSCustomTouchBarItem : NSTouchBarItem {
@private
    NSView *_view; NSViewController *_viewController; NSString *_customizationLabel;
    long long _preferredPopoverTransposerPriority; Class _preferredPopoverTransposerClass; double _preferredZOrder;
}
@property (retain) NSView *view;
@property (retain) NSViewController *viewController;
@property (copy) NSString *customizationLabel;
@property (retain) NSView *viewForCustomizationPalette;
@property (retain) NSView *viewForCustomizationPreview;
@property NSSize preferredSizeForCustomizationPalette;
@property long long preferredPopoverTransposerPriority;
@property Class preferredPopoverTransposerClass;
@property double preferredZOrder;
@end

@interface NSGroupTouchBarItem : NSTouchBarItem {
@private
    NSTouchBar *_groupTouchBar; NSString *_customizationLabel; long long _groupUserInterfaceLayoutDirection;
    struct { unsigned int hasAutomaticLayoutDirection:1; unsigned int reserved:31; } _gtbiFlags;
    id _private;
}
+ (instancetype)groupItemWithIdentifier:(NSString *)identifier items:(NSArray *)items;
@property (retain) NSTouchBar *groupTouchBar;
@property (copy) NSString *customizationLabel;
@property long long groupUserInterfaceLayoutDirection;
@property BOOL prefersEqualWidths;
@property double preferredItemWidth;
@end

@interface NSPickerTouchBarItem : NSTouchBarItem {
@private
    NSString *_customizationLabel; id _pickerView;
}
+ (instancetype)pickerTouchBarItemWithIdentifier:(NSString *)identifier labels:(NSArray *)labels selectionMode:(NSInteger)mode target:(id)target action:(SEL)action;
+ (instancetype)pickerTouchBarItemWithIdentifier:(NSString *)identifier images:(NSArray *)images selectionMode:(NSInteger)mode target:(id)target action:(SEL)action;
@property NSInteger controlRepresentation;
@property (copy) NSString *collapsedRepresentationLabel;
@property (retain) NSImage *collapsedRepresentationImage;
@property NSInteger selectedIndex;
@property (copy) NSColor *selectionColor;
@property NSInteger selectionMode;
@property NSInteger numberOfOptions;
@property (weak) id target;
@property SEL action;
@property (getter=isEnabled) BOOL enabled;
@property (copy) NSString *customizationLabel;
- (NSString *)labelAtIndex:(NSInteger)index;
- (NSImage *)imageAtIndex:(NSInteger)index;
- (void)setLabel:(NSString *)label atIndex:(NSInteger)index;
- (void)setImage:(NSImage *)image atIndex:(NSInteger)index;
@end

@interface NSPopoverTouchBarItem : NSTouchBarItem {
@private
    NSTouchBar *_popoverTouchBar; NSTouchBar *_pressAndHoldTouchBar; id _overlay; NSString *_customizationLabel;
    NSView *_collapsedRepresentation; NSImage *_collapsedRepresentationImage; NSString *_collapsedRepresentationLabel;
    id _closeButtonHandler;
    unsigned int _showsCloseButton:1; unsigned int _showsControlStrip:1;
    unsigned int _collapsedRepresentationChevronBehavior:2; unsigned int _preventUserDismissal:1;
}
@property (retain) NSTouchBar *popoverTouchBar;
@property (copy) NSString *customizationLabel;
@property (retain) NSView *collapsedRepresentation;
@property (retain) NSImage *collapsedRepresentationImage;
@property (retain) NSString *collapsedRepresentationLabel;
@property (retain) NSTouchBar *pressAndHoldTouchBar;
@property BOOL showsCloseButton;
@property (readonly, getter=isPresented) BOOL presented;
@property (copy) id closeButtonHandler;
- (void)showPopover:(id)sender;
- (void)dismissPopover:(id)sender;
@end

@interface NSSliderTouchBarItem : NSTouchBarItem {
@private
    NSView *_view; id _autounbinder; __weak id _target; SEL _action; NSString *_customizationLabel;
}
@property double value;
@property double minimumValue;
@property double maximumValue;
@property double incrementValue;
@property (retain) NSSlider *slider;
@property double doubleValue;
@property (copy) NSString *label;
@property (weak) id target;
@property SEL action;
@property (copy) NSString *customizationLabel;
@end

@interface NSColorPickerTouchBarItem : NSTouchBarItem {
@private
    id _overlay; NSString *_customizationLabel; NSColor *_color; __weak id _target; SEL _action; long long _mode;
    NSView *_view; NSString *_buttonTitle; NSImage *_buttonImage; id _colorList; id _autounbinder;
    NSArray *_allowedColorSpaces; signed char _showsAlpha; signed char _supportsPressAndHoldVariants; signed char _enabled;
}
+ (instancetype)colorPickerWithIdentifier:(NSString *)identifier;
+ (instancetype)colorPickerWithIdentifier:(NSString *)identifier buttonImage:(NSImage *)image;
+ (instancetype)colorPickerWithIdentifier:(NSString *)identifier buttonTitle:(NSString *)title;
@property long long mode;
@property (copy) NSColor *color;
@property BOOL showsAlpha;
@property (copy) NSArray *allowedColorSpaces;
@property (copy) NSString *customizationLabel;
@property (weak) id target;
@property SEL action;
@property (getter=isEnabled) BOOL enabled;
@end

@interface NSSharingServicePickerTouchBarItem : NSTouchBarItem {
@private
    NSPopoverTouchBarItem *_internalPopoverItem; id _pickerViewController;
    NSString *_customizationLabel; id<NSSharingServicePickerTouchBarItemDelegate> _delegate;
}
@property (copy) NSString *customizationLabel;
@property (weak) id<NSSharingServicePickerTouchBarItemDelegate> delegate;
@property (getter=isEnabled) BOOL enabled;
@property (copy) NSString *buttonTitle;
@property (retain) NSImage *buttonImage;
@property (readonly, copy) NSArray *items;
@property (copy) NSArray *sharingItems;
@end

@interface NSOtherItemsProxyTouchBarItem : NSTouchBarItem
@end

@interface NSButtonGroupTouchBarItem : NSCustomTouchBarItem {
@private
    unsigned long long _compressionOption; unsigned long long _defaultButtonImagePosition; double _preferredButtonWidth;
}
@property (readonly) NSInteger viewCount;
@property unsigned long long compressionOption;
@property unsigned long long defaultButtonImagePosition;
@property double preferredButtonWidth;
@property double buttonSpacing;
- (void)addView:(NSView *)view;
- (void)insertView:(NSView *)view atIndex:(NSInteger)index;
- (void)removeView:(NSView *)view;
@end
