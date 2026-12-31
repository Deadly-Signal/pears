// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>

@class NSArray, NSDictionary, NSMutableArray, NSMutableDictionary, NSError;
@class NSIndexSet, NSMutableIndexSet, NSPredicate, NSUserDefaults, NSString;

@interface NSController : NSObject {
@private
    id _modelObservingTracker;
    id _expectedObservingInfo;
    id _singleValueAccessor;
    int _specialPurposeType;
    id _bindingAdaptor;
    NSMutableArray *_editors;
    NSMutableArray *_declaredKeys;
    NSMutableDictionary *_dependentKeyToModelKeyTable;
    NSMutableDictionary *_modelKeyToDependentKeyTable;
    NSMutableArray *_modelKeysToRefreshEachTime;
    struct {
        unsigned int _alwaysPresentsApplicationModalAlerts:1;
        unsigned int _refreshesAllModelKeys:1;
        unsigned int _multipleObservedModelObjects:1;
        unsigned int _isEditing:1;
        unsigned int _reservedController:28;
    } _bindingsControllerFlags;
}
@property (readonly, getter=isEditing) BOOL editing;
@property BOOL alwaysPresentsApplicationModalAlerts;
- (BOOL)commitEditing;
- (BOOL)commitEditingAndReturnError:(NSError **)error;
- (void)discardEditing;
- (void)objectDidBeginEditing:(id)editor;
- (void)objectDidEndEditing:(id)editor;
- (void)commitEditingWithDelegate:(id)delegate didCommitSelector:(SEL)selector
                      contextInfo:(void *)contextInfo;
@end

@interface NSObjectController : NSController {
@protected
    id _content;
    id _objectHandler;
    id _managedProxy;
    struct {
        unsigned int _editable:1;
        unsigned int _automaticallyPreparesContent:1;
        unsigned int _hasLoadedData:1;
        unsigned int _explicitlyCannotAdd:1;
        unsigned int _explicitlyCannotRemove:1;
        unsigned int _isUsingManagedProxy:1;
        unsigned int _hasFetched:1;
        unsigned int _batches:1;
        unsigned int _reservedObjectController:24;
    } _objectControllerFlags;
    NSString *_objectClassName;
    Class _objectClass;
    NSArray *_contentObjectArray;
}
- (instancetype)initWithContent:(id)content;
@property (retain) id content;
@property (readonly) id contentObject;
@property (readonly) id selection;
@property (readonly, copy) NSArray *selectedObjects;
@property (copy) NSString *entityName;
@property (retain) NSPredicate *fetchPredicate;
@property Class objectClass;
@property (getter=isEditable) BOOL editable;
@property BOOL automaticallyPreparesContent;
@property (readonly) BOOL canAdd;
@property (readonly) BOOL canRemove;
- (id)newObject;
- (void)prepareContent;
- (void)addObject:(id)object;
- (void)removeObject:(id)object;
- (void)add:(id)sender;
- (void)remove:(id)sender;
@end

@interface NSArrayController : NSObjectController {
@protected
    id _rearrangementExtensions;
    NSMutableArray *_temporaryWorkObjects;
    struct {
        unsigned int _avoidsEmptySelection:1;
        unsigned int _preservesSelection:1;
        unsigned int _selectsInsertedObjects:1;
        unsigned int _alwaysUsesMultipleValuesMarker:1;
        unsigned int _refreshesAllModelObjects:1;
        unsigned int _filterRestrictsInsertion:1;
        unsigned int _overridesArrangeObjects:1;
        unsigned int _overridesDidChangeArrangementCriteria:1;
        unsigned int _explicitlyCannotInsert:1;
        unsigned int _generatedEmptyArray:1;
        unsigned int _isObservingKeyPathsThroughArrangedObjects:1;
        unsigned int _arrangedObjectsIsMutable:1;
        unsigned int _clearsFilterPredicateOnInsertion:1;
        unsigned int _skipSortingAfterFetch:1;
        unsigned int _automaticallyRearrangesObjects:1;
        unsigned int _reservedArrayController:17;
    } _arrayControllerFlags;
    unsigned long long _observedIndexHint;
    NSMutableIndexSet *_selectionIndexes;
    NSMutableArray *_objects;
    NSIndexSet *_cachedSelectedIndexes;
    NSArray *_cachedSelectedObjects;
    NSArray *_arrangedObjects;
}
@property (readonly, strong) NSArray *arrangedObjects;
@property (copy) NSArray *sortDescriptors;
@property (retain) NSPredicate *filterPredicate;
@property BOOL automaticallyRearrangesObjects;
@property BOOL avoidsEmptySelection;
@property BOOL preservesSelection;
@property BOOL selectsInsertedObjects;
@property BOOL alwaysUsesMultipleValuesMarker;
@property BOOL clearsFilterPredicateOnInsertion;
@property (readonly, copy) NSIndexSet *selectionIndexes;
@property (readonly) NSUInteger selectionIndex;
@property (readonly, copy) NSArray *selectedObjects;
@property (readonly) BOOL canInsert;
@property (readonly) BOOL canSelectNext;
@property (readonly) BOOL canSelectPrevious;
- (NSArray *)arrangeObjects:(NSArray *)objects;
- (void)rearrangeObjects;
- (void)addObjects:(NSArray *)objects;
- (void)insertObject:(id)object atArrangedObjectIndex:(NSUInteger)index;
- (void)insertObjects:(NSArray *)objects atArrangedObjectIndexes:(NSIndexSet *)indexes;
- (void)removeObjectAtArrangedObjectIndex:(NSUInteger)index;
- (void)removeObjectsAtArrangedObjectIndexes:(NSIndexSet *)indexes;
- (BOOL)setSelectionIndexes:(NSIndexSet *)indexes;
- (BOOL)setSelectionIndex:(NSUInteger)index;
- (BOOL)setSelectedObjects:(NSArray *)objects;
- (void)selectNext:(id)sender;
- (void)selectPrevious:(id)sender;
- (void)didChangeArrangementCriteria;
@end

@interface NSDictionaryController : NSArrayController {
@protected
    id _contentDictionary;
    NSString *_initialKey;
    id _initialValue;
    NSUInteger _minimumInsertionKeyIndex;
    NSString *_localizedKeyStringsFileName;
    NSDictionary *_localizedKeyForKeyDictionary;
    NSDictionary *_keyForLocalizedKeyDictionary;
    NSArray *_includedKeys;
    NSArray *_excludedKeys;
    struct {
        unsigned int _deepCopiesValues:1;
        unsigned int _suppressBuildingDictionary:1;
        unsigned int _reservedDictionaryController:30;
    } _dictionaryControllerFlags;
}
@property (copy) NSString *initialKey;
@property (retain) id initialValue;
@property (copy) NSArray *includedKeys;
@property (copy) NSArray *excludedKeys;
@property (copy) NSDictionary *localizedKeyDictionary;
@property (copy) NSString *localizedKeyTable;
@property BOOL deepCopiesValues;
@end

@interface NSDictionaryControllerKeyValuePair : NSObject
@property (copy) NSString *key;
@property (retain) id value;
@property (copy) NSString *localizedKey;
@property (readonly, getter=isExplicitlyIncluded) BOOL explicitlyIncluded;
- (BOOL)validateValue:(id *)value error:(NSError **)error;
@end

@interface NSUserDefaultsController : NSController {
@private
    NSUserDefaults *_defaults;
    NSMutableDictionary *_valueBuffer;
    NSDictionary *_initialValues;
    struct {
        unsigned int _sharedInstance:1;
        unsigned int _appliesImmediately:1;
        unsigned int _reservedUserDefaultsController:30;
    } _userDefaultsControllerFlags;
}
+ (instancetype)sharedUserDefaultsController;
- (instancetype)initWithDefaults:(NSUserDefaults *)defaults
                   initialValues:(NSDictionary *)values;
@property (readonly) NSUserDefaults *defaults;
@property (copy) NSDictionary *initialValues;
@property BOOL appliesImmediately;
@property (readonly) BOOL hasUnappliedChanges;
@property (readonly) id values;
- (void)revert:(id)sender;
- (void)revertToInitialValues:(id)sender;
- (void)save:(id)sender;
@end
