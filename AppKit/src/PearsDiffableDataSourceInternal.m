// SPDX-License-Identifier: MIT
#import <AppKit/PearsDiffableDataSourceInternal.h>
#import <AppKit/NSCollectionViewCompositionalLayout.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSOrderedSet.h>
#import <Foundation/NSSet.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>
#import <Foundation/NSException.h>
#import <AppKit/NSCollectionViewUpdateItem.h>
#import <objc/message.h>
#import <objc/runtime.h>

static char PearsPrivateSnapshotStorageKey;
static char PearsPrivateCollectionViewKey;
static char PearsPrivateSupplementaryProviderKey;
static char PearsPrivateSnapshotSourceKey;

@implementation _NSDiffableDataSource
- (instancetype)init { if ((self = [super init]) != nil) _dsImpl = [[__NSDiffableDataSource alloc] init]; return self; }
- (id)snapshot { return [(id)_dsImpl snapshot]; }
- (long long)numberOfItems { return [[self snapshot] numberOfItems]; }
- (long long)numberOfSections { return [[self snapshot] numberOfSections]; }
- (NSArray *)sectionIdentifiers { return [[self snapshot] sectionIdentifiers]; }
- (NSArray *)itemIdentifiers { return [[self snapshot] itemIdentifiers]; }
- (void)applySnapshot:(id)snapshot { [(id)_dsImpl applySnapshot:snapshot]; }
- (void)applyDifferencesFromSnapshot:(id)snapshot { [self applyDifferencesFromSnapshot:snapshot completion:nil]; }
- (void)applyDifferencesFromSnapshot:(id)snapshot completion:(void (^)(void))completion { [(id)_dsImpl applyDifferencesFromSnapshot:snapshot animatingDifferences:YES completion:completion]; }
- (void)reloadFromSnapshot:(id)snapshot { [self reloadFromSnapshot:snapshot completion:nil]; }
- (void)reloadFromSnapshot:(id)snapshot completion:(void (^)(void))completion { [(id)_dsImpl reloadFromSnapshot:snapshot completion:completion]; }
- (id)itemIdentifierForIndexPath:(NSIndexPath *)path { return [[self snapshot] itemIdentifierForIndexPath:path]; }
- (id)indexPathForItemIdentifier:(id)identifier { return [[self snapshot] indexPathForItemIdentifier:identifier]; }
@end

@implementation _NSDiffableDataSourceSnapshot
- (id)dsImpl { return _dsImpl; }
@end
@implementation _NSDiffableDataSourceSnapshotter
@end

@implementation _NSDiffableDataSourceState
- (instancetype)init { return [self initWithGenerationID:[NSUUID UUID] identifiers:[NSOrderedSet orderedSet] sections:[NSOrderedSet orderedSet] dataSourceSnapshot:nil]; }
- (instancetype)initWithGenerationID:(NSUUID *)generation identifiers:(NSOrderedSet *)identifiers sections:(NSOrderedSet *)sections dataSourceSnapshot:(id)snapshot
{
    if ((self = [super init]) != nil) { _generationID = generation ?: [NSUUID UUID]; _identifiers = [identifiers copy] ?: [NSOrderedSet orderedSet]; _sections = [sections copy] ?: [NSOrderedSet orderedSet]; _dataSourceSnapshot = snapshot; }
    return self;
}
- (NSUUID *)generationID { return _generationID; }
- (NSOrderedSet *)identifiers { return _identifiers; }
- (NSOrderedSet *)sections { return _sections; }
- (id)dataSourceSnapshot { return _dataSourceSnapshot; }
- (long long)numberOfItems { return (long long)_identifiers.count; }
- (long long)numberOfSections { return (long long)_sections.count; }
- (NSArray *)sectionIdentifiers { return _sections.array; }
- (NSArray *)itemIdentifiers { return _identifiers.array; }
- (id)sectionIdentifierForIndex:(long long)i { return i >= 0 && (NSUInteger)i < _sections.count ? [_sections objectAtIndex:(NSUInteger)i] : nil; }
- (long long)indexOfSectionIdentifier:(id)i { NSUInteger n = [_sections indexOfObject:i]; return n == NSNotFound ? -1 : (long long)n; }
- (long long)indexOfItemIdentifier:(id)i { NSUInteger n = [_identifiers indexOfObject:i]; return n == NSNotFound ? -1 : (long long)n; }
- (long long)numberOfItemsInSection:(id)section { return [self itemIdentifiersInSectionWithIdentifier:section].count; }
- (NSArray *)itemIdentifiersInSectionWithIdentifier:(id)section { id s = _dataSourceSnapshot; if ([s respondsToSelector:@selector(itemIdentifiersInSectionWithIdentifier:)]) return [s itemIdentifiersInSectionWithIdentifier:section]; if ([s respondsToSelector:@selector(objectForKey:)]) return [s objectForKey:section] ?: @[]; return @[]; }
- (id)itemIdentifierForIndexPath:(NSIndexPath *)path { NSArray *items = [self itemIdentifiersInSectionWithIdentifier:[self sectionIdentifierForIndex:path.length > 1 ? [path indexAtPosition:0] : 0]]; NSUInteger n = path.length ? [path indexAtPosition:path.length - 1] : NSNotFound; return n < items.count ? items[n] : nil; }
- (id)indexPathForItemIdentifier:(id)identifier
{
    id s = _dataSourceSnapshot;
    if ([s respondsToSelector:@selector(indexPathForItemIdentifier:)])
        return [s indexPathForItemIdentifier:identifier];
    for (NSUInteger sectionIndex = 0; sectionIndex < _sections.count; ++sectionIndex) {
        NSArray *items = [self itemIdentifiersInSectionWithIdentifier:[_sections objectAtIndex:sectionIndex]];
        NSUInteger itemIndex = [items indexOfObject:identifier];
        if (itemIndex != NSNotFound) {
            NSUInteger indexes[2] = { sectionIndex, itemIndex };
            return [NSIndexPath indexPathWithIndexes:indexes length:2];
        }
    }
    return nil;
}
- (id)copyWithZone:(NSZone *)zone { (void)zone; return [[_NSDiffableDataSourceState alloc] initWithGenerationID:_generationID identifiers:_identifiers sections:_sections dataSourceSnapshot:_dataSourceSnapshot]; }
@end

@implementation _NSDiffableDataSourceDiffer
@synthesize beforeDataSourceState = _beforeDataSourceState, afterDataSourceState = _afterDataSourceState;
+ (instancetype)differWithBeforeDataSourceState:(id)before afterDataSourceState:(id)after { _NSDiffableDataSourceDiffer *d = [[self alloc] init]; d.beforeDataSourceState = before; d.afterDataSourceState = after; return d; }
- (NSArray *)computeUpdates
{
    NSMutableArray *updates = [NSMutableArray array];
    _NSDiffableDataSourceState *beforeState = _beforeDataSourceState;
    _NSDiffableDataSourceState *afterState = _afterDataSourceState;
    if (beforeState == nil || afterState == nil) return updates;
    NSArray *beforeSections = beforeState.sectionIdentifiers;
    NSArray *afterSections = afterState.sectionIdentifiers;
    for (id identifier in beforeState.itemIdentifiers) {
        id oldPath = [beforeState indexPathForItemIdentifier:identifier];
        id newPath = [afterState indexPathForItemIdentifier:identifier];
        if (newPath == nil) {
            [updates addObject:[[ _NSGenericCollectionViewUpdateItem alloc]
                initWithInitialIndexPath:oldPath finalIndexPath:nil
                updateAction:2]];
        } else if (![oldPath isEqual:newPath]) {
            [updates addObject:[[ _NSGenericCollectionViewUpdateItem alloc]
                initWithInitialIndexPath:oldPath finalIndexPath:newPath
                updateAction:3]];
        }
    }
    for (id identifier in afterState.itemIdentifiers) {
        if ([beforeState indexPathForItemIdentifier:identifier] == nil) {
            [updates addObject:[[ _NSGenericCollectionViewUpdateItem alloc]
                initWithInitialIndexPath:nil
                finalIndexPath:[afterState indexPathForItemIdentifier:identifier]
                updateAction:1]];
        }
    }
    // Section topology changes are included as section update items so clients
    // can distinguish them from item operations and choose a safe reload path.
    for (NSUInteger i = 0; i < beforeSections.count; ++i) {
        id section = beforeSections[i];
        if (![afterSections containsObject:section]) {
            NSUInteger indexes[1] = { i };
            [updates addObject:[[ _NSGenericCollectionViewUpdateItem alloc]
                initWithInitialIndexPath:[NSIndexPath indexPathWithIndexes:indexes length:1]
                finalIndexPath:nil updateAction:2]];
        }
    }
    for (NSUInteger i = 0; i < afterSections.count; ++i) {
        id section = afterSections[i];
        if (![beforeSections containsObject:section]) {
            NSUInteger indexes[1] = { i };
            [updates addObject:[[ _NSGenericCollectionViewUpdateItem alloc]
                initWithInitialIndexPath:nil
                finalIndexPath:[NSIndexPath indexPathWithIndexes:indexes length:1]
                updateAction:1]];
        }
    }
    return updates;
}
@end

@implementation _NSDiffableDataSourceViewUpdater
@synthesize updatesSink = _updatesSink, nsCollectionView = _nsCollectionView, sinkKind = _sinkKind, dataSourceSnapshot = _dataSourceSnapshot, hasPerformedInitialUpdate = _hasPerformedInitialUpdate;
- (instancetype)initWithNSCollectionView:(NSCollectionView *)view { if ((self = [super init]) != nil) _nsCollectionView = view; return self; }
- (instancetype)initWithCollectionViewUpdatesSink:(id)sink { if ((self = [super init]) != nil) _updatesSink = sink; return self; }
@end

@implementation __NSDiffableDataSource
- (instancetype)initWithNSCollectionView:(NSCollectionView *)view itemProvider:(id)provider
{
    if ((self = [super init]) != nil) { _nsCollectionView = view; _collectionViewItemProvider = [provider copy]; _state = [[_NSDiffableDataSourceState alloc] init]; _viewUpdater = [[_NSDiffableDataSourceViewUpdater alloc] initWithNSCollectionView:view]; [view setDataSource:(id)self]; }
    return self;
}
- (id)snapshot { return objc_getAssociatedObject(self, &PearsPrivateSnapshotStorageKey); }
- (void)applySnapshot:(id)snapshot { [self applyDifferencesFromSnapshot:snapshot animatingDifferences:NO completion:nil]; }
- (void)reloadFromSnapshot:(id)snapshot completion:(void (^)(void))completion { [self applyDifferencesFromSnapshot:snapshot animatingDifferences:NO completion:completion]; }
- (void)applyDifferencesFromSnapshot:(id)snapshot animatingDifferences:(BOOL)animated completion:(void (^)(void))completion
{
    if (snapshot == nil) { if (completion) completion(); return; }
    id oldSnapshot = [self snapshot];
    id newSnapshot = [snapshot copy];
    _NSDiffableDataSourceState *before = [oldSnapshot respondsToSelector:@selector(state)] ? [oldSnapshot state] : nil;
    _NSDiffableDataSourceState *after = [newSnapshot respondsToSelector:@selector(state)] ? [newSnapshot state] : nil;
    objc_setAssociatedObject(self, &PearsPrivateSnapshotStorageKey, newSnapshot, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    _state = after ?: _state;
    BOOL sectionsChanged = before != nil && after != nil &&
        ![before.sectionIdentifiers isEqualToArray:after.sectionIdentifiers];
    if (!animated || _nsCollectionView == nil || before == nil || after == nil || sectionsChanged) {
        [_nsCollectionView reloadData];
    } else {
        NSArray *updates = [[_NSDiffableDataSourceDiffer differWithBeforeDataSourceState:before
            afterDataSourceState:after] computeUpdates];
        NSMutableSet *deletes = [NSMutableSet set];
        NSMutableSet *inserts = [NSMutableSet set];
        for (_NSGenericCollectionViewUpdateItem *update in updates) {
            if (update.indexPathBeforeUpdate.length <= 1 ||
                update.indexPathAfterUpdate.length <= 1) continue;
            if (update.indexPathBeforeUpdate != nil)
                [deletes addObject:update.indexPathBeforeUpdate];
            if (update.indexPathAfterUpdate != nil)
                [inserts addObject:update.indexPathAfterUpdate];
        }
        if (deletes.count != 0) [_nsCollectionView deleteItemsAtIndexPaths:deletes];
        if (inserts.count != 0) [_nsCollectionView insertItemsAtIndexPaths:inserts];
        if (deletes.count == 0 && inserts.count == 0 && [updates count] != 0)
            [_nsCollectionView reloadData];
    }
    if (completion != nil) completion();
}
- (NSInteger)numberOfSectionsInCollectionView:(NSCollectionView *)view { (void)view; return [self snapshot] ? [[self snapshot] numberOfSections] : 0; }
- (NSInteger)collectionView:(NSCollectionView *)view numberOfItemsInSection:(NSInteger)section { (void)view; id s = [self snapshot]; id identifier = [s respondsToSelector:@selector(sectionIdentifierForIndex:)] ? [s sectionIdentifierForIndex:section] : nil; return identifier ? ((NSInteger (*)(id, SEL, id))objc_msgSend)(s, @selector(numberOfItemsInSection:), identifier) : 0; }
- (id)collectionView:(NSCollectionView *)view itemForRepresentedObjectAtIndexPath:(NSIndexPath *)path { id item = [[self snapshot] itemIdentifierForIndexPath:path]; return item && _collectionViewItemProvider ? ((id (^)(id,id,id))_collectionViewItemProvider)(view,path,item) : nil; }
@end

@implementation __NSDiffableDataSourceSnapshot
- (instancetype)init { if ((self = [super init]) != nil) { _state = [[_NSDiffableDataSourceState alloc] init]; _pendingSnapshotUpdates = [NSMutableArray array]; } return self; }
- (id)copyWithZone:(NSZone *)zone { (void)zone; __NSDiffableDataSourceSnapshot *copy = [[self.class alloc] init]; copy->_state = [_state copy]; copy->_pendingSnapshotUpdates = [_pendingSnapshotUpdates mutableCopy]; return copy; }
- (id)state { return _state; }
- (long long)numberOfItems { return _state.numberOfItems; }
- (long long)numberOfSections { return _state.numberOfSections; }
- (NSArray *)sectionIdentifiers { return _state.sectionIdentifiers; }
- (NSArray *)itemIdentifiers { return _state.itemIdentifiers; }
- (void)appendSectionsWithIdentifiers:(NSArray *)identifiers { NSMutableOrderedSet *s = [_state.sections mutableCopy]; for (id i in identifiers) if (i && ![s containsObject:i]) [s addObject:i]; _state = [[_NSDiffableDataSourceState alloc] initWithGenerationID:nil identifiers:_state.identifiers sections:s dataSourceSnapshot:_state.dataSourceSnapshot]; }
- (void)appendItemsWithIdentifiers:(NSArray *)identifiers { [self appendItemsWithIdentifiers:identifiers intoSectionWithIdentifier:_state.sections.firstObject]; }
- (void)appendItemsWithIdentifiers:(NSArray *)identifiers intoSectionWithIdentifier:(id)section
{
    NSMutableArray *all = [_state.identifiers.array mutableCopy]; for (id i in identifiers) if (i && ![all containsObject:i]) [all addObject:i];
    NSMutableDictionary *items = [objc_getAssociatedObject(self, &PearsPrivateSnapshotSourceKey) mutableCopy] ?: [NSMutableDictionary dictionary];
    NSMutableArray *sectionItems = [items[section] mutableCopy] ?: [NSMutableArray array]; for (id i in identifiers) if (i && ![sectionItems containsObject:i]) [sectionItems addObject:i]; if (section) items[section] = sectionItems;
    id source = [items copy]; objc_setAssociatedObject(self, &PearsPrivateSnapshotSourceKey, source, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    _state = [[_NSDiffableDataSourceState alloc] initWithGenerationID:nil identifiers:[NSOrderedSet orderedSetWithArray:all] sections:_state.sections dataSourceSnapshot:source];
}
- (void)deleteAllItems { [self deleteItemsWithIdentifiers:_state.itemIdentifiers]; }
- (void)deleteItemsWithIdentifiers:(NSArray *)identifiers
{
    NSSet *removed = [NSSet setWithArray:identifiers ?: @[]];
    NSMutableArray *all = [_state.identifiers.array mutableCopy];
    [all removeObjectsInArray:removed.allObjects];
    NSMutableDictionary *source = [_state.dataSourceSnapshot mutableCopy] ?: [NSMutableDictionary dictionary];
    for (id section in _state.sections) {
        NSMutableArray *sectionItems = [source[section] mutableCopy] ?: [NSMutableArray array];
        [sectionItems removeObjectsInArray:removed.allObjects];
        source[section] = [sectionItems copy];
    }
    id sourceCopy = [source copy];
    objc_setAssociatedObject(self, &PearsPrivateSnapshotSourceKey, sourceCopy, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    _state = [[_NSDiffableDataSourceState alloc] initWithGenerationID:nil
        identifiers:[NSOrderedSet orderedSetWithArray:all] sections:_state.sections
        dataSourceSnapshot:sourceCopy];
}
- (void)deleteSectionsWithIdentifiers:(NSArray *)identifiers
{
    NSSet *removed = [NSSet setWithArray:identifiers ?: @[]];
    NSMutableOrderedSet *sections = [_state.sections mutableCopy];
    [sections minusSet:removed];
    NSMutableDictionary *source = [_state.dataSourceSnapshot mutableCopy] ?: [NSMutableDictionary dictionary];
    for (id section in removed) [source removeObjectForKey:section];
    NSMutableArray *items = [NSMutableArray array];
    for (id section in sections) [items addObjectsFromArray:source[section] ?: @[]];
    id sourceCopy = [source copy];
    objc_setAssociatedObject(self, &PearsPrivateSnapshotSourceKey, sourceCopy, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    _state = [[_NSDiffableDataSourceState alloc] initWithGenerationID:nil
        identifiers:[NSOrderedSet orderedSetWithArray:items] sections:sections
        dataSourceSnapshot:sourceCopy];
}
@end

@implementation _NSCollectionViewCompositionalLayoutMutableConfiguration
@synthesize scrollDirection = _scrollDirection, interSectionSpacing = _interSectionSpacing, boundarySupplementaryItems = _boundarySupplementaryItems;
+ (instancetype)defaultConfiguration { return [[self alloc] initWithScrollDirection:0 interSectionSpacing:0 boundarySupplememtaryItems:@[]]; }
- (instancetype)initWithScrollDirection:(long long)d interSectionSpacing:(double)s boundarySupplememtaryItems:(NSArray *)items { if ((self = [super init]) != nil) { _scrollDirection = d; _interSectionSpacing = s; _boundarySupplementaryItems = [items copy] ?: @[]; } return self; }
- (id)copyWithZone:(NSZone *)zone { (void)zone; return [[self.class alloc] initWithScrollDirection:_scrollDirection interSectionSpacing:_interSectionSpacing boundarySupplememtaryItems:_boundarySupplementaryItems]; }
- (id)_apiRepresentation { return [self copy]; }
@end

@implementation _NSCollectionViewCompositionalLayout
@synthesize scrollDirection = _scrollDirection, boundarySupplementaryItems = _boundarySupplementaryItems, supplementaryItems = _supplementaryItems;
- (instancetype)initWithLayoutSection:(id)section { return [self initWithLayoutSection:section configuration:nil]; }
- (instancetype)initWithLayoutSection:(id)section configuration:(id)configuration { self = [super initWithSection:section configuration:configuration]; if (self) { _scrollDirection = configuration ? [configuration scrollDirection] : 0; _boundarySupplementaryItems = [[configuration boundarySupplementaryItems] copy] ?: @[]; _supplementaryItems = @[]; } return self; }
- (instancetype)initWithLayoutSectionProvider:(id)provider { return [self initWithLayoutSectionProvider:provider configuration:nil]; }
- (instancetype)initWithLayoutSectionProvider:(id)provider configuration:(id)configuration { self = [super initWithSectionProvider:provider configuration:configuration]; if (self) { _scrollDirection = configuration ? [configuration scrollDirection] : 0; _boundarySupplementaryItems = [[configuration boundarySupplementaryItems] copy] ?: @[]; _supplementaryItems = @[]; } return self; }
@end

@implementation _NSCollectionViewDiffableDataSource
- (instancetype)initWithCollectionView:(NSCollectionView *)view itemProvider:(id)provider
{
    self = [super init];
    if (self) {
        objc_setAssociatedObject(self, &PearsPrivateCollectionViewKey, view, OBJC_ASSOCIATION_ASSIGN);
        _dsImpl = [[__NSDiffableDataSource alloc] initWithNSCollectionView:view itemProvider:provider];
        [view setDataSource:(id)self];
    }
    return self;
}
- (NSCollectionView *)collectionView { return objc_getAssociatedObject(self, &PearsPrivateCollectionViewKey); }
- (id)supplementaryViewProvider { return objc_getAssociatedObject(self, &PearsPrivateSupplementaryProviderKey); }
- (void)setSupplementaryViewProvider:(id)p
{
    id copied = [p copy];
    objc_setAssociatedObject(self, &PearsPrivateSupplementaryProviderKey, copied, OBJC_ASSOCIATION_COPY_NONATOMIC);
    if ([_dsImpl respondsToSelector:@selector(setNsSupplementaryViewProvider:)])
        ((void (*)(id, SEL, id))objc_msgSend)(_dsImpl, @selector(setNsSupplementaryViewProvider:), copied);
}
- (id)supplementaryReuseIdentifierProvider { return _supplementaryReuseIdentifierProvider; }
- (void)setSupplementaryReuseIdentifierProvider:(id)p { _supplementaryReuseIdentifierProvider = [p copy]; }
- (id)supplementaryConfigurationHandler { return _supplementaryConfigurationHandler; }
- (void)setSupplementaryConfigurationHandler:(id)p { _supplementaryConfigurationHandler = [p copy]; }
- (NSInteger)numberOfSectionsInCollectionView:(NSCollectionView *)view
{
    return [_dsImpl numberOfSectionsInCollectionView:view];
}
- (NSInteger)collectionView:(NSCollectionView *)view numberOfItemsInSection:(NSInteger)section
{
    return [_dsImpl collectionView:view numberOfItemsInSection:section];
}
- (id)collectionView:(NSCollectionView *)view itemForRepresentedObjectAtIndexPath:(NSIndexPath *)path
{
    return [_dsImpl collectionView:view itemForRepresentedObjectAtIndexPath:path];
}
- (id)collectionView:(NSCollectionView *)view viewForSupplementaryElementOfKind:(id)kind atIndexPath:(NSIndexPath *)path
{
    id provider = [self supplementaryViewProvider];
    return provider ? ((id (^)(id, id, id))provider)(view, kind, path) : nil;
}
@end

@implementation _NSCollectionViewFeedbackLoopDebugger
- (instancetype)init { if ((self = [super init]) != nil) { currentlyTrackedChangeRecords = [NSMutableArray array]; invalidationRecords = [NSMutableArray array]; updateVisibleCellsRecords = [NSMutableArray array]; } return self; }
- (void)recordGenericChangeWithMessage:(id)m { if (m) [currentlyTrackedChangeRecords addObject:m]; }
- (void)recordInvalidationWithContext:(id)c { if (c) [invalidationRecords addObject:c]; }
- (void)recordUpdateVisibleCellsScheduledWithCallStack:(id)s { if (s) [updateVisibleCellsRecords addObject:s]; }
- (void)printCollectedRecordsAndRaiseException:(id)e {
    NSString *reason = [e respondsToSelector:@selector(reason)] ? [e reason] :
        (e != nil ? [e description] : @"Collection view update feedback loop detected.");
    NSString *details = [NSString stringWithFormat:
        @"%@\nChanges: %@\nInvalidations: %@\nVisible-cell updates: %@",
        reason ?: @"Collection view update feedback loop detected.",
        [currentlyTrackedChangeRecords copy] ?: @[],
        [invalidationRecords copy] ?: @[],
        [updateVisibleCellsRecords copy] ?: @[]];
    if ([e isKindOfClass:[NSException class]]) {
        NSException *exception = e;
        @throw [NSException exceptionWithName:exception.name ?: @"NSInternalInconsistencyException"
                                       reason:details userInfo:exception.userInfo];
    }
    @throw [NSException exceptionWithName:@"NSInternalInconsistencyException"
                                   reason:details userInfo:@{}];
}
@end

@implementation _NSGenericCollectionViewUpdateItem
@synthesize identifier = _identifier, isAppendingSectionInsert = _isAppendingSectionInsert;
- (instancetype)initWithAction:(long long)action forIndexPath:(NSIndexPath *)path { return [self initWithInitialIndexPath:path finalIndexPath:nil updateAction:action]; }
- (instancetype)initWithInitialIndexPath:(NSIndexPath *)initial finalIndexPath:(NSIndexPath *)final updateAction:(long long)action { if ((self = [super init]) != nil) { _initialIndexPath = initial; _finalIndexPath = final; _action = action; } return self; }
- (instancetype)initWithNSCollectionViewUpdateItem:(id)item
{
    id before = [item valueForKey:@"indexPathBeforeUpdate"];
    id after = [item valueForKey:@"indexPathAfterUpdate"];
    id action = [item valueForKey:@"action"];
    long long actionValue = action ? ((long long (*)(id, SEL))objc_msgSend)(action, @selector(longLongValue)) : 0;
    return [self initWithInitialIndexPath:before finalIndexPath:after updateAction:actionValue];
}
- (NSIndexPath *)indexPathBeforeUpdate { return _initialIndexPath; }
- (NSIndexPath *)indexPathAfterUpdate { return _finalIndexPath; }
- (long long)action { return _action; }
- (signed char)isSectionOperation { return (_initialIndexPath.length <= 1 || _finalIndexPath.length <= 1); }
- (NSIndexPath *)indexPath { return _initialIndexPath ?: _finalIndexPath; }
- (NSIndexPath *)newIndexPath { return _finalIndexPath; }
- (void)_setNewIndexPath:(NSIndexPath *)path { _finalIndexPath = path; }
- (signed char)shouldReconfigure { return _shouldReconfigure; }
- (void)setShouldReconfigure:(signed char)value { _shouldReconfigure = value; }
- (NSIndexPath *)_indexPath { return [self indexPath]; }
- (NSIndexPath *)_newIndexPath { return _finalIndexPath; }
- (signed char)_shouldReconfigure { return _shouldReconfigure; }
- (void)_setShouldReconfigure:(signed char)value { _shouldReconfigure = value; }
- (signed char)_isSectionOperation { return [self isSectionOperation]; }
- (signed char)isEqualToUpdate:(id)item { return item && _action == [item action] && ((_initialIndexPath == [item indexPathBeforeUpdate]) || [_initialIndexPath isEqual:[item indexPathBeforeUpdate]]) && ((_finalIndexPath == [item indexPathAfterUpdate]) || [_finalIndexPath isEqual:[item indexPathAfterUpdate]]); }
- (id)revertedUpdate { return [[self.class alloc] initWithInitialIndexPath:_finalIndexPath finalIndexPath:_initialIndexPath updateAction:_action]; }
- (id)copyWithZone:(NSZone *)zone { (void)zone; _NSGenericCollectionViewUpdateItem *copy = [[self.class alloc] initWithInitialIndexPath:_initialIndexPath finalIndexPath:_finalIndexPath updateAction:_action]; copy.identifier = _identifier; copy.isAppendingSectionInsert = _isAppendingSectionInsert; copy.shouldReconfigure = _shouldReconfigure; return copy; }
@end
