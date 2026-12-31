// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSView.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSIndexSet.h>

@class NSCollectionViewLayout;
@class NSCollectionViewItem;
@class NSNib;
@class NSMutableArray;
@class NSSet;

@protocol NSCollectionViewDataSource <NSObject>
- (id)collectionView:(id)collectionView itemForRepresentedObjectAtIndexPath:(id)indexPath;
- (NSInteger)collectionView:(id)collectionView numberOfItemsInSection:(NSInteger)section;
@optional
- (NSInteger)numberOfSectionsInCollectionView:(id)collectionView;
- (id)collectionView:(id)collectionView
    viewForSupplementaryElementOfKind:(id)kind atIndexPath:(id)indexPath;
@end

@protocol NSCollectionViewDelegate <NSObject>
@optional
- (void)collectionView:(id)collectionView
    didSelectItemsAtIndexPaths:(NSSet *)indexPaths;
- (void)collectionView:(id)collectionView
  didDeselectItemsAtIndexPaths:(NSSet *)indexPaths;
- (BOOL)collectionView:(id)collectionView shouldSelectItemsAtIndexPaths:(NSSet *)indexPaths;
- (BOOL)collectionView:(id)collectionView shouldDeselectItemsAtIndexPaths:(NSSet *)indexPaths;
- (NSUInteger)collectionView:(id)collectionView validateDrop:(id)draggingInfo
              proposedIndex:(NSInteger *)index
              dropOperation:(NSInteger *)operation;
- (BOOL)collectionView:(id)collectionView acceptDrop:(id)draggingInfo
                 index:(NSInteger)index dropOperation:(NSInteger)operation;
@end

@interface NSCollectionView : NSView {
@private
    // The local NSView extent is four bytes shorter than Tahoe's superclass
    // extent; occupy Tahoe's existing superclass tail gap before local fields.
    unsigned char _tahoeSuperclassAlignmentGap[4];
    signed char _isObservingContentInsetsChanges;
    NSArray *_content;
    NSMutableIndexSet *_selectionIndexes;
    NSCollectionViewItem *_itemPrototype;
    NSSize _minItemSize;
    NSSize _maxItemSize;
    unsigned long long _maxGridRows;
    unsigned long long _maxGridColumns;
    NSArray *_backgroundColors;
    NSMutableArray *_displayedItems;
    double _animationDuration;
    struct {
        unsigned int isFirstResponder : 1;
        unsigned int invalidateItemViews : 1;
        unsigned int selectable : 1;
        unsigned int allowsMultipleSelection : 1;
        unsigned int avoidsEmptySelection : 1;
        unsigned int superviewIsClipView : 1;
        unsigned int needsUpdateGrid : 1;
        unsigned int gridSettingsNeedUpdate : 1;
        unsigned int guardSetFrameSize : 1;
        unsigned int canDisplayItems : 1;
        unsigned int animateForDrag : 1;
        unsigned int unarchiving : 1;
        unsigned int observingScroll : 1;
        unsigned int scheduledResize : 1;
        unsigned int observingClipFrameChanges : 1;
        unsigned int allowsSectionDrop : 1;
        unsigned int backgroundViewScrollsWithContent : 1;
        unsigned int opensGaps : 1;
        unsigned int leavesDragItemsVisible : 1;
        unsigned int visMode : 1;
        unsigned int restoringState : 1;
        unsigned int needsResize : 1;
        unsigned int itemPrototypeInitialized : 1;
        unsigned int reserved : 10;
    } _cvFlags;
    id _delegate;
    NSMutableArray *_backgroundLayers;
    NSSize _storedFrameSize;
    NSNib *_cachedNib;
    char *_animTimerCancel;
    NSArray *_removedItems;
    NSArray *_addedItems;
    NSIndexSet *_addedItemIndexes;
    char *_resizeTimerCancel;
    NSIndexSet *_draggedIndexes;
    unsigned long long _draggingSourceOperationMaskForLocal;
    unsigned long long _draggingSourceOperationMaskForNonLocal;
    long long _currentDropIndex;
    long long _currentDropSpaceIndex;
    long long _shiftRow;
    unsigned long long _currentDragOperation;
    long long _currentDropOperation;
    id _draggingInfo;
    char *_dragTimerCancel;
    NSSize _scrollPadding;
    id _private;
    void *_reserved[11];
    id _internalAppIntentsDataSourcePayloadProvider;
    signed char _disableResponsiveScrollingForPinnedViews;
    signed char _inResizeFitContentAndClipView;
}
@property (nonatomic, weak) id<NSCollectionViewDataSource> dataSource;
@property (nonatomic, weak) id<NSCollectionViewDelegate> delegate;
@property (nonatomic, copy) NSArray *content;
@property (nonatomic, retain) NSCollectionViewLayout *collectionViewLayout;
@property (nonatomic, copy) NSArray *backgroundColors;
@property (nonatomic, readonly) NSInteger numberOfSections;
@property (nonatomic, getter=isSelectable) signed char selectable;
@property (nonatomic) signed char allowsMultipleSelection;
@property (nonatomic) signed char allowsEmptySelection;
@property (nonatomic, copy) NSIndexSet *selectionIndexes;
// Index paths use the collection view's current section/item counts. Flat
// selectionIndexes remain a compatibility view over section-ordered items.
@property (nonatomic, copy) NSSet *selectionIndexPaths;
- (void)reloadData;
- (NSInteger)numberOfItemsInSection:(NSInteger)section;
- (id)itemAtIndex:(NSUInteger)index;
- (id)indexPathForItemAtPoint:(NSPoint)point;
- (id)indexPathForItem:(id)item;
- (NSSet *)indexPathsForVisibleItems;
- (NSArray *)visibleItems;
- (void)scrollToItemAtIndexPath:(id)indexPath scrollPosition:(NSUInteger)position;
- (void)scrollToItemsAtIndexPaths:(id)indexPaths scrollPosition:(NSUInteger)position;
- (void)selectItemAtIndexPath:(id)indexPath scrollPosition:(NSUInteger)position;
- (void)selectItemsAtIndexPaths:(id)indexPaths scrollPosition:(NSUInteger)position;
- (void)deselectItemAtIndexPath:(id)indexPath;
- (void)deselectItemsAtIndexPaths:(id)indexPaths;
- (void)deselectAll:(id)sender;
- (id)itemAtIndexPath:(id)indexPath;
- (NSRect)frameForItemAtIndex:(NSUInteger)index;
- (id)layoutAttributesForItemAtIndexPath:(id)indexPath;
- (id)layoutAttributesForSupplementaryElementOfKind:(id)kind
                                        atIndexPath:(id)indexPath;
- (void)registerClass:(Class)itemClass forItemWithIdentifier:(id)identifier;
- (void)registerClass:(Class)itemClass forItemWithReuseIdentifier:(id)identifier;
- (void)registerClass:(Class)viewClass forSupplementaryViewOfKind:(id)kind
    withReuseIdentifier:(id)identifier;
- (void)reuseItem:(id)item withIdentifier:(id)identifier;
- (void)reuseSupplementaryView:(id)view forElementKind:(id)kind
               withIdentifier:(id)identifier;
- (id)makeItemWithIdentifier:(id)identifier forIndexPath:(id)indexPath;
- (id)makeSupplementaryViewOfKind:(id)kind withIdentifier:(id)identifier
                     forIndexPath:(id)indexPath;
- (id)dequeueReusableItemWithReuseIdentifier:(id)identifier
                                forIndexPath:(id)indexPath;
- (id)dequeueReusableSupplementaryViewOfKind:(id)kind
                         withReuseIdentifier:(id)identifier
                                forIndexPath:(id)indexPath;
- (void)layout;
- (void)invalidateCollectionViewLayout;
- (id)hitTest:(NSPoint)point;
- (void)moveLeft:(id)sender;
- (void)moveRight:(id)sender;
- (void)moveUp:(id)sender;
- (void)moveDown:(id)sender;
- (void)insertItemsAtIndexPaths:(NSSet *)indexPaths;
- (void)deleteItemsAtIndexPaths:(NSSet *)indexPaths;
- (NSUInteger)draggingEntered:(id)sender;
- (NSUInteger)draggingUpdated:(id)sender;
- (BOOL)prepareForDragOperation:(id)sender;
- (BOOL)performDragOperation:(id)sender;
- (void)draggingExited:(id)sender;
- (void)concludeDragOperation:(id)sender;
@end
