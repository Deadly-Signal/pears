// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSRuleEditor.h>
#import <Foundation/NSArray.h>
@class NSPredicate, NSPredicateEditorRowTemplate;
@interface NSPredicateEditor : NSRuleEditor {
@private
    NSArray *_rootTrees;
    id _allTemplates;
    NSArray *_rootHeaderTrees;
    id _predicateTarget;
    SEL _predicateAction;
    struct { unsigned int suppressAction:4, reserved:28; } _peFlags;
}
@property (copy) NSArray *rowTemplates;
@property (readonly, copy) NSPredicate *predicate;
- (NSPredicate *)objectValue;
- (void)setObjectValue:(id)value;
- (void)setPredicate:(NSPredicate *)predicate;
- (void)reloadCriteria;
@end

@interface NSPredicateEditorRowTemplate : NSObject <NSCoding, NSCopying> {
@private
    NSInteger _templateType;
    NSUInteger _predicateOptions;
    NSUInteger _predicateModifier;
    NSUInteger _leftAttributeType;
    NSUInteger _rightAttributeType;
    NSArray *_views;
    struct { unsigned int leftIsWildcard:1, rightIsWildcard:1, reserved:30; } _ptFlags;
}
- (instancetype)initWithLeftExpressions:(NSArray *)left rightExpressions:(NSArray *)right modifier:(NSUInteger)modifier operators:(NSArray *)operators options:(NSUInteger)options;
- (instancetype)initWithLeftExpressions:(NSArray *)left rightExpressionAttributeType:(NSUInteger)type modifier:(NSUInteger)modifier operators:(NSArray *)operators options:(NSUInteger)options;
- (instancetype)initWithCompoundTypes:(NSArray *)types;
@property (readonly, copy) NSArray *templateViews;
@property (readonly, copy) NSArray *leftExpressions;
@property (readonly, copy) NSArray *rightExpressions;
@property (readonly) NSUInteger rightExpressionAttributeType;
@property (readonly) NSUInteger modifier;
@property (readonly, copy) NSArray *operators;
@property (readonly) NSUInteger options;
@property (readonly, copy) NSArray *compoundTypes;
- (NSPredicate *)predicateWithSubpredicates:(NSArray *)predicates;
- (NSArray *)displayableSubpredicatesOfPredicate:(NSPredicate *)predicate;
- (double)matchForPredicate:(NSPredicate *)predicate;
- (void)setPredicate:(NSPredicate *)predicate;
@end
