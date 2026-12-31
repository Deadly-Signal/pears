// SPDX-License-Identifier: MIT
#import <AppKit/NSRuleEditor.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSCompoundPredicate.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSIndexSet.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSPredicate.h>
#import <Foundation/NSString.h>
#import <objc/runtime.h>

static const void *NSRuleEditorStateKey = &NSRuleEditorStateKey;

@interface NSRuleEditorState : NSObject
@property (nonatomic, strong) NSMutableArray *rows;
@property (nonatomic, strong) NSMutableIndexSet *selection;
@property (nonatomic, copy) NSDictionary *formatting;
@property (nonatomic, copy) NSString *criteriaPath;
@property (nonatomic, copy) NSString *displayPath;
@property (nonatomic, copy) NSString *subrowsPath;
@property (nonatomic, copy) NSString *typePath;
@property double rowHeight;
@property BOOL canRemoveAll;
@end
@implementation NSRuleEditorState
- (instancetype)init { if ((self = [super init])) { _rows = [NSMutableArray array]; _selection = [NSMutableIndexSet indexSet]; _rowHeight = 25.0; } return self; }
@end
static NSRuleEditorState *State(NSRuleEditor *editor, BOOL create) {
    NSRuleEditorState *s = objc_getAssociatedObject(editor, NSRuleEditorStateKey);
    if (!s && create) { s = [NSRuleEditorState new]; objc_setAssociatedObject(editor, NSRuleEditorStateKey, s, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
    return s;
}

@implementation NSRuleEditor
- (instancetype)initWithFrame:(NSRect)frame { if ((self = [super initWithFrame:frame])) { _ruleEditorFlags.editable = 1; _rowCache = [NSMutableArray array]; _slices = [NSMutableArray array]; [self reloadCriteria]; } return self; }
- (id<NSRuleEditorDelegate>)delegate { return _ruleDelegate; }
- (void)setDelegate:(id<NSRuleEditorDelegate>)delegate { _ruleDelegate = delegate; [self reloadCriteria]; }
- (NSDictionary *)formattingDictionary { return State(self, YES).formatting; }
- (void)setFormattingDictionary:(NSDictionary *)d { State(self, YES).formatting = [d copy]; [self reloadCriteria]; }
- (NSString *)formattingStringsFilename { return _stringsFileName; }
- (void)setFormattingStringsFilename:(NSString *)s { _stringsFileName = [s copy]; }
- (NSUInteger)nestingMode { return (NSUInteger)_nestingMode; }
- (void)setNestingMode:(NSUInteger)m { _nestingMode = (NSInteger)m; }
- (double)rowHeight { return State(self, YES).rowHeight; }
- (void)setRowHeight:(double)v { if (v > 0) State(self, YES).rowHeight = v; }
- (signed char)isEditable { return (signed char)_ruleEditorFlags.editable; }
- (void)setEditable:(signed char)v { _ruleEditorFlags.editable = v != 0; }
- (signed char)canRemoveAllRows { return (signed char)State(self, YES).canRemoveAll; }
- (void)setCanRemoveAllRows:(signed char)v { State(self, YES).canRemoveAll = v != 0; }
- (NSInteger)numberOfRows { return (NSInteger)State(self, YES).rows.count; }
- (NSIndexSet *)selectedRowIndexes { return [State(self, YES).selection copy]; }
- (Class)rowClass { return _rowClass; }
- (void)setRowClass:(Class)c { _rowClass = c; }
#define PATH_ACCESSORS(NAME, FIELD, IVAR) \
- (NSString *)NAME { return State(self, YES).FIELD; } \
- (void)set##IVAR:(NSString *)v { State(self, YES).FIELD = [v copy]; }
PATH_ACCESSORS(criteriaKeyPath, criteriaPath, CriteriaKeyPath)
PATH_ACCESSORS(displayValuesKeyPath, displayPath, DisplayValuesKeyPath)
PATH_ACCESSORS(subrowsKeyPath, subrowsPath, SubrowsKeyPath)
PATH_ACCESSORS(rowTypeKeyPath, typePath, RowTypeKeyPath)
#undef PATH_ACCESSORS
- (NSArray *)criteriaForRow:(NSInteger)row { if (row < 0 || (NSUInteger)row >= State(self, YES).rows.count) return @[]; id a = State(self, YES).rows[(NSUInteger)row][@"criteria"]; return [a isKindOfClass:[NSArray class]] ? a : @[]; }
- (NSArray *)displayValuesForRow:(NSInteger)row { if (row < 0 || (NSUInteger)row >= State(self, YES).rows.count) return @[]; id a = State(self, YES).rows[(NSUInteger)row][@"values"]; return [a isKindOfClass:[NSArray class]] ? a : @[]; }
- (NSInteger)rowForDisplayValue:(id)value { NSArray *rows = State(self, YES).rows; for (NSUInteger i = 0; i < rows.count; i++) if ([[self displayValuesForRow:(NSInteger)i] containsObject:value]) return (NSInteger)i; return NSNotFound; }
- (NSUInteger)rowTypeForRow:(NSInteger)row { if (row < 0 || (NSUInteger)row >= State(self, YES).rows.count) return 0; return [State(self, YES).rows[(NSUInteger)row][@"type"] unsignedIntegerValue]; }
- (NSInteger)parentRowForRow:(NSInteger)row { if (row < 0 || (NSUInteger)row >= State(self, YES).rows.count) return -1; return [State(self, YES).rows[(NSUInteger)row][@"parent"] integerValue]; }
- (NSIndexSet *)subrowIndexesForRow:(NSInteger)row { NSMutableIndexSet *set = [NSMutableIndexSet indexSet]; if (row < 0 || row >= self.numberOfRows) return set; for (NSInteger i = row + 1; i < self.numberOfRows; i++) { NSInteger parent = [self parentRowForRow:i]; if (parent >= 0 && parent < row) break; if (parent == row) [set addIndex:(NSUInteger)i]; } return set; }
- (NSPredicate *)predicateForRow:(NSInteger)row { if (row < 0 || (NSUInteger)row >= State(self, YES).rows.count) return nil; return State(self, YES).rows[(NSUInteger)row][@"predicate"]; }
- (NSPredicate *)predicate {
    // TODO: Build leaf comparisons once delegate predicate-parts results are
    // represented as expression/operator/value objects by the binding backend.
    NSMutableArray *p = [NSMutableArray array];
    for (NSInteger i = 0; i < self.numberOfRows; i++) {
        NSPredicate *q = [self predicateForRow:i];
        if (q != nil && [self parentRowForRow:i] < 0)
            [p addObject:q];
    }
    return p.count ? [NSCompoundPredicate andPredicateWithSubpredicates:p] : nil;
}
- (void)reloadCriteria { [self reloadPredicate]; }
- (void)reloadPredicate { _predicate = self.predicate; }
- (void)addRow:(id)sender { (void)sender; [self insertRowAtIndex:self.numberOfRows withType:0 asSubrowOfRow:-1 animate:0]; }
- (void)insertRowAtIndex:(NSInteger)index withType:(NSUInteger)type asSubrowOfRow:(NSInteger)parent animate:(signed char)animate { (void)animate; NSRuleEditorState *s = State(self, YES); if (index < 0 || (NSUInteger)index > s.rows.count) index = (NSInteger)s.rows.count; NSDictionary *r = @{@"criteria":@[], @"values":@[], @"type":@(type), @"parent":@(parent)}; [s.rows insertObject:r atIndex:(NSUInteger)index]; [self reloadPredicate]; }
- (void)removeRowAtIndex:(NSInteger)index { if (index >= 0 && (NSUInteger)index < State(self, YES).rows.count) [self removeRowsAtIndexes:[NSIndexSet indexSetWithIndex:(NSUInteger)index] includeSubrows:1]; }
- (void)removeRowsAtIndexes:(NSIndexSet *)indexes includeSubrows:(signed char)subrows { NSRuleEditorState *s = State(self, YES); NSMutableIndexSet *remove = [indexes mutableCopy]; if (subrows) [indexes enumerateIndexesUsingBlock:^(NSUInteger idx, BOOL *stop) { (void)stop; NSIndexSet *children = [self subrowIndexesForRow:(NSInteger)idx]; [remove addIndexes:children]; }]; [remove enumerateIndexesWithOptions:NSEnumerationReverse usingBlock:^(NSUInteger idx, BOOL *stop) { (void)stop; if (idx < s.rows.count && (s.canRemoveAll || s.rows.count > 1)) [s.rows removeObjectAtIndex:idx]; }]; [s.selection removeIndexes:remove]; [self reloadPredicate]; }
- (void)setCriteria:(NSArray *)criteria andDisplayValues:(NSArray *)values forRowAtIndex:(NSInteger)index { NSRuleEditorState *s = State(self, YES); if (index < 0 || (NSUInteger)index >= s.rows.count) return; NSMutableDictionary *r = [s.rows[(NSUInteger)index] mutableCopy]; r[@"criteria"] = [criteria copy] ?: @[]; r[@"values"] = [values copy] ?: @[]; s.rows[(NSUInteger)index] = r; [self reloadPredicate]; }
- (void)selectRowIndexes:(NSIndexSet *)indexes byExtendingSelection:(signed char)extend { NSRuleEditorState *s = State(self, YES); if (!extend) [s.selection removeAllIndexes]; [indexes enumerateIndexesUsingBlock:^(NSUInteger i, BOOL *stop) { (void)stop; if (i < s.rows.count) [s.selection addIndex:i]; }]; }
@end

