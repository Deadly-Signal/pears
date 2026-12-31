// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSController.h>
#import <AppKit/NSTreeNode.h>

@class NSIndexPath;

@interface NSTreeController : NSObjectController {
@private
    id _treeControllerReserved1;
    NSArray *_modelObservingKeyPaths;
    id _treeStructureObservers;
    id _arrangedObjects;
    id _rootNode;
    id _selectionIndexPaths;
    struct {
        unsigned int _avoidsEmptySelection:1;
        unsigned int _preservesSelection:1;
        unsigned int _selectsInsertedObjects:1;
        unsigned int _explicitlyCannotInsert:1;
        unsigned int _explicitlyCannotInsertChild:1;
        unsigned int _explicitlyCannotAddChild:1;
        unsigned int _alwaysUsesMultipleValuesMarker:1;
        unsigned int _observingThroughArrangedObjects:1;
        unsigned int _mutatingNodes:1;
        unsigned int _performingFetch:1;
        unsigned int _skipSortingAfterFetch:1;
        unsigned int _usesIdenticalComparisonOfModelObjects:1;
        unsigned int _reservedTreeController:20;
    } _treeControllerFlags;
    NSArray *_selectedObjects;
    NSString *_childrenKeyPath;
    NSString *_countKeyPath;
    NSString *_leafKeyPath;
    NSArray *_sortDescriptors;
}
@property (readonly) NSTreeNode *arrangedObjects;
@property (copy) NSString *childrenKeyPath;
@property (copy) NSString *countKeyPath;
@property (copy) NSString *leafKeyPath;
@property (copy) NSArray *sortDescriptors;
@property (retain) id content;
@property (readonly) signed char canInsert;
@property (readonly) signed char canInsertChild;
@property (readonly) signed char canAddChild;
@property signed char avoidsEmptySelection;
@property signed char preservesSelection;
@property signed char selectsInsertedObjects;
@property signed char alwaysUsesMultipleValuesMarker;
@property (readonly, copy) NSArray *selectedObjects;
@property (readonly, copy) NSArray *selectionIndexPaths;
@property (readonly, copy) NSIndexPath *selectionIndexPath;
@property (readonly, copy) NSArray *selectedNodes;
- (void)addObject:(id)object;
- (void)addChildObject:(id)object;
- (void)addChild:(id)child;
- (void)insert:(id)sender;
- (void)insertObject:(id)object atArrangedObjectIndexPath:(NSIndexPath *)path;
- (void)insertObjects:(NSArray *)objects atArrangedObjectIndexPaths:(NSArray *)paths;
- (void)insertChild:(id)child;
- (void)removeObject:(id)object;
- (void)remove:(id)sender;
- (void)removeObjectAtArrangedObjectIndexPath:(NSIndexPath *)path;
- (void)removeObjectsAtArrangedObjectIndexPaths:(NSArray *)paths;
- (void)moveNode:(NSTreeNode *)node toIndexPath:(NSIndexPath *)path;
- (void)moveNodes:(NSArray *)nodes toIndexPath:(NSIndexPath *)path;
- (void)moveNodes:(NSArray *)nodes toIndexPaths:(NSArray *)paths;
- (signed char)setSelectionIndexPath:(NSIndexPath *)path;
- (signed char)setSelectionIndexPaths:(NSArray *)paths;
- (id)newObject;
- (id)newChildObject;
- (id)createChildNodeForRepresentedObject:(id)object;
- (void)rearrangeObjects;
- (NSString *)childrenKeyPathForNode:(NSTreeNode *)node;
- (NSString *)countKeyPathForNode:(NSTreeNode *)node;
- (NSString *)leafKeyPathForNode:(NSTreeNode *)node;
@end
