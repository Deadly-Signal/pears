// SPDX-License-Identifier: MIT
#import <AppKit/NSPredicateEditor.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>
#import <Foundation/NSPredicate.h>
#import <Foundation/NSComparisonPredicate.h>
#import <Foundation/NSCompoundPredicate.h>
#import <objc/runtime.h>

static const void *NSPredicateTemplateStateKey = &NSPredicateTemplateStateKey;
@interface NSPredicateTemplateState : NSObject
@property (nonatomic, strong) NSArray *left;
@property (nonatomic, strong) NSArray *right;
@property (nonatomic, strong) NSArray *operators;
@property (nonatomic, strong) NSArray *compound;
@property (nonatomic, strong) NSArray *views;
@property NSUInteger modifier;
@property NSUInteger options;
@property NSUInteger rightType;
@end
@implementation NSPredicateTemplateState
@end
static NSPredicateTemplateState *TemplateState(NSPredicateEditorRowTemplate *t, BOOL create) {
    NSPredicateTemplateState *s = objc_getAssociatedObject(t, NSPredicateTemplateStateKey);
    if (!s && create) { s = [NSPredicateTemplateState new]; objc_setAssociatedObject(t, NSPredicateTemplateStateKey, s, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
    return s;
}

@implementation NSPredicateEditorRowTemplate
- (instancetype)init { if ((self = [super init])) _templateType = 0; return self; }
- (instancetype)initWithLeftExpressions:(NSArray *)left rightExpressions:(NSArray *)right modifier:(NSUInteger)modifier operators:(NSArray *)operators options:(NSUInteger)options {
    if ((self = [self init])) { NSPredicateTemplateState *s = TemplateState(self, YES); s.left = [left copy] ?: @[]; s.right = [right copy] ?: @[]; s.modifier = modifier; s.operators = [operators copy] ?: @[]; s.options = options; }
    return self;
}
- (instancetype)initWithLeftExpressions:(NSArray *)left rightExpressionAttributeType:(NSUInteger)type modifier:(NSUInteger)modifier operators:(NSArray *)operators options:(NSUInteger)options {
    if ((self = [self initWithLeftExpressions:left rightExpressions:@[] modifier:modifier operators:operators options:options])) TemplateState(self, YES).rightType = type;
    return self;
}
- (instancetype)initWithCompoundTypes:(NSArray *)types { if ((self = [self init])) { _templateType = 1; TemplateState(self, YES).compound = [types copy] ?: @[]; } return self; }
- (NSArray *)leftExpressions { return TemplateState(self, YES).left ?: @[]; }
- (NSArray *)rightExpressions { return TemplateState(self, YES).right ?: @[]; }
- (NSUInteger)rightExpressionAttributeType { return TemplateState(self, YES).rightType; }
- (NSUInteger)modifier { return TemplateState(self, YES).modifier; }
- (NSArray *)operators { return TemplateState(self, YES).operators ?: @[]; }
- (NSUInteger)options { return TemplateState(self, YES).options; }
- (NSArray *)compoundTypes { return TemplateState(self, YES).compound ?: @[]; }
- (NSArray *)templateViews { return TemplateState(self, YES).views ?: @[]; }
- (void)_setTemplateViews:(NSArray *)views { TemplateState(self, YES).views = [views copy]; }
- (NSPredicate *)predicateWithSubpredicates:(NSArray *)predicates {
    if (_templateType != 1) return predicates.firstObject;
    NSUInteger kind = [self.compoundTypes.firstObject unsignedIntegerValue];
    if (kind == NSOrPredicateType) return [NSCompoundPredicate orPredicateWithSubpredicates:predicates];
    if (kind == NSNotPredicateType) return predicates.count ? [NSCompoundPredicate notPredicateWithSubpredicate:predicates.firstObject] : nil;
    return [NSCompoundPredicate andPredicateWithSubpredicates:predicates];
}
- (NSArray *)displayableSubpredicatesOfPredicate:(NSPredicate *)predicate {
    return [predicate isKindOfClass:[NSCompoundPredicate class]] ? [(NSCompoundPredicate *)predicate subpredicates] : (predicate ? @[predicate] : @[]);
}
- (double)matchForPredicate:(NSPredicate *)predicate {
    if (!predicate) return 0.0;
    return [predicate isKindOfClass:_templateType == 1 ? [NSCompoundPredicate class] : [NSComparisonPredicate class]] ? 1.0 : 0.0;
}
- (void)setPredicate:(NSPredicate *)predicate
{
    // A template without instantiated controls has no expression-value storage
    // to update. Preserve the API as a safe no-op until view binding exists.
    (void)predicate;
    // TODO: Push comparison expression/operator/options into instantiated template controls.
}
- (id)copyWithZone:(NSZone *)zone {
    NSPredicateEditorRowTemplate *copy = [[[self class] allocWithZone:zone] init];
    copy->_templateType = _templateType; copy->_predicateOptions = _predicateOptions; copy->_predicateModifier = _predicateModifier; copy->_leftAttributeType = _leftAttributeType; copy->_rightAttributeType = _rightAttributeType;
    NSPredicateTemplateState *a = TemplateState(self, YES), *b = TemplateState(copy, YES);
    b.left = [a.left copy]; b.right = [a.right copy]; b.operators = [a.operators copy]; b.compound = [a.compound copy]; b.views = [a.views copy]; b.modifier = a.modifier; b.options = a.options; b.rightType = a.rightType;
    return copy;
}
- (void)encodeWithCoder:(NSCoder *)coder {
    [coder encodeObject:self.leftExpressions forKey:@"leftExpressions"]; [coder encodeObject:self.rightExpressions forKey:@"rightExpressions"];
    [coder encodeObject:self.operators forKey:@"operators"]; [coder encodeObject:self.compoundTypes forKey:@"compoundTypes"];
    [coder encodeInteger:(NSInteger)self.modifier forKey:@"modifier"]; [coder encodeInteger:(NSInteger)self.options forKey:@"options"]; [coder encodeInteger:(NSInteger)_templateType forKey:@"templateType"];
}
- (instancetype)initWithCoder:(NSCoder *)coder {
    if ((self = [self init])) {
        _templateType = [coder decodeIntegerForKey:@"templateType"]; NSPredicateTemplateState *s = TemplateState(self, YES);
        s.left = [coder decodeObjectForKey:@"leftExpressions"] ?: @[]; s.right = [coder decodeObjectForKey:@"rightExpressions"] ?: @[];
        s.operators = [coder decodeObjectForKey:@"operators"] ?: @[]; s.compound = [coder decodeObjectForKey:@"compoundTypes"] ?: @[];
        s.modifier = (NSUInteger)[coder decodeIntegerForKey:@"modifier"]; s.options = (NSUInteger)[coder decodeIntegerForKey:@"options"];
    }
    return self;
}
@end
