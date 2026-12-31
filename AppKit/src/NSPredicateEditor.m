// SPDX-License-Identifier: MIT
#import <AppKit/NSPredicateEditor.h>
#import <AppKit/NSControl.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>
#import <Foundation/NSPredicate.h>
#import <Foundation/NSComparisonPredicate.h>
#import <Foundation/NSExpression.h>
#import <Foundation/NSCompoundPredicate.h>
#import <objc/runtime.h>

static const void *NSPredicateEditorTemplatesKey = &NSPredicateEditorTemplatesKey;
@implementation NSPredicateEditor
- (NSArray *)rowTemplates { return objc_getAssociatedObject(self, NSPredicateEditorTemplatesKey) ?: @[]; }
- (void)setRowTemplates:(NSArray *)templates { objc_setAssociatedObject(self, NSPredicateEditorTemplatesKey, [templates copy] ?: @[], OBJC_ASSOCIATION_COPY_NONATOMIC); [self reloadCriteria]; }
- (NSPredicate *)predicate { return _rootTrees.firstObject; }
- (NSPredicate *)objectValue { return self.predicate; }
- (void)setObjectValue:(id)value { [self setPredicate:value]; }
- (void)setPredicate:(NSPredicate *)predicate { _rootTrees = predicate ? @[predicate] : @[]; [super reloadCriteria]; }
- (void)reloadCriteria { [super reloadCriteria]; }
@end
