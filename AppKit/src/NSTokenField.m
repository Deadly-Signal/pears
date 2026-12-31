// SPDX-License-Identifier: MIT
#import <AppKit/NSTokenField.h>
#import <AppKit/NSTokenFieldCell.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSCharacterSet.h>
#import <Foundation/NSMapTable.h>
#import <objc/runtime.h>
#import <objc/message.h>

static char PearsTokenFieldDelegateMapKey;
static char PearsTokenFieldStateKey;

static NSMutableDictionary *PearsTokenFieldState(NSTokenField *field, BOOL create)
{
    NSMutableDictionary *state = objc_getAssociatedObject(field, &PearsTokenFieldStateKey);
    if (state == nil && create) {
        state = [NSMutableDictionary dictionary];
        objc_setAssociatedObject(field, &PearsTokenFieldStateKey, state,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return state;
}

@implementation NSTokenField

+ (double)defaultCompletionDelay { return 0.5; }
+ (NSCharacterSet *)defaultTokenizingCharacterSet
{
    return [NSCharacterSet characterSetWithCharactersInString:@",;"];
}

- (void)_commonInit
{
    if (self.cell == nil || ![self.cell isKindOfClass:[NSTokenFieldCell class]]) {
        [self setCell:[[NSTokenFieldCell alloc] initTextCell:@""]];
    }
    NSTokenFieldCell *cell = (NSTokenFieldCell *)self.cell;
    cell.delegate = (id<NSTokenFieldCellDelegate>)self;
    cell.tokenizingCharacterSet = self.tokenizingCharacterSet;
}

- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    if (self != nil) {
        self.tokenizingCharacterSet = [[self class] defaultTokenizingCharacterSet];
        self.completionDelay = [[self class] defaultCompletionDelay];
        [self _commonInit];
    }
    return self;
}

- (id<NSTokenFieldDelegate>)delegate
{
    NSMapTable *map = objc_getAssociatedObject([NSTokenField class],
                                                &PearsTokenFieldDelegateMapKey);
    return [map objectForKey:self];
}

- (void)setDelegate:(id<NSTokenFieldDelegate>)delegate
{
    @synchronized ([NSTokenField class]) {
        NSMapTable *map = objc_getAssociatedObject([NSTokenField class],
                                                    &PearsTokenFieldDelegateMapKey);
        if (map == nil) {
            map = [NSMapTable weakToWeakObjectsMapTable];
            objc_setAssociatedObject([NSTokenField class], &PearsTokenFieldDelegateMapKey,
                                     map, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        if (delegate == nil)
            [map removeObjectForKey:self];
        else
            [map setObject:delegate forKey:self];
        [self _commonInit];
    }
}

- (NSUInteger)tokenStyle
{
    return [PearsTokenFieldState(self, NO)[@"tokenStyle"] unsignedIntegerValue];
}
- (void)setTokenStyle:(NSUInteger)value
{
    PearsTokenFieldState(self, YES)[@"tokenStyle"] = @(value);
    if ([self.cell respondsToSelector:@selector(setTokenStyle:)])
        ((void (*)(id, SEL, NSUInteger))objc_msgSend)(self.cell,
            @selector(setTokenStyle:), value);
    [self setNeedsDisplay:YES];
}
- (double)completionDelay
{
    id value = PearsTokenFieldState(self, NO)[@"completionDelay"];
    return value == nil ? [[self class] defaultCompletionDelay] : [value doubleValue];
}
- (void)setCompletionDelay:(double)value
{
    if (value < 0.0)
        value = 0.0;
    PearsTokenFieldState(self, YES)[@"completionDelay"] = @(value);
    if ([self.cell respondsToSelector:@selector(setCompletionDelay:)])
        ((void (*)(id, SEL, double))objc_msgSend)(self.cell,
            @selector(setCompletionDelay:), value);
}
- (NSCharacterSet *)tokenizingCharacterSet
{
    return PearsTokenFieldState(self, NO)[@"tokenizingCharacterSet"] ?:
        [[self class] defaultTokenizingCharacterSet];
}
- (void)setTokenizingCharacterSet:(NSCharacterSet *)set
{
    PearsTokenFieldState(self, YES)[@"tokenizingCharacterSet"] =
        set ?: [[self class] defaultTokenizingCharacterSet];
    if ([self.cell respondsToSelector:@selector(setTokenizingCharacterSet:)])
        ((void (*)(id, SEL, id))objc_msgSend)(self.cell,
            @selector(setTokenizingCharacterSet:), self.tokenizingCharacterSet);
}
- (id)tokenFieldCell { return [self.cell isKindOfClass:[NSTokenFieldCell class]] ?
    self.cell : nil; }
- (BOOL)displaysTokenWhileEditing
{
    return [PearsTokenFieldState(self, NO)[@"displaysTokenWhileEditing"] boolValue];
}
- (void)setDisplaysTokenWhileEditing:(BOOL)value
{
    PearsTokenFieldState(self, YES)[@"displaysTokenWhileEditing"] = @(value);
}

- (id)tokenFieldCell:(id)cell completionsForSubstring:(NSString *)substring
        indexOfToken:(NSInteger)token indexOfSelectedItem:(NSInteger *)index
{
    id<NSTokenFieldDelegate> delegate = self.delegate;
    return [delegate respondsToSelector:_cmd] ?
        [delegate tokenFieldCell:cell completionsForSubstring:substring
                    indexOfToken:token indexOfSelectedItem:index] : @[];
}
- (id)tokenFieldCell:(id)cell representedObjectForEditingString:(NSString *)string
{
    id<NSTokenFieldDelegate> delegate = self.delegate;
    return [delegate respondsToSelector:_cmd] ?
        [delegate tokenFieldCell:cell representedObjectForEditingString:string] : string;
}
- (id)tokenFieldCell:(id)cell editingStringForRepresentedObject:(id)object
{
    id<NSTokenFieldDelegate> delegate = self.delegate;
    return [delegate respondsToSelector:_cmd] ?
        [delegate tokenFieldCell:cell editingStringForRepresentedObject:object] : [object description];
}
- (id)tokenFieldCell:(id)cell displayStringForRepresentedObject:(id)object
{
    id<NSTokenFieldDelegate> delegate = self.delegate;
    return [delegate respondsToSelector:_cmd] ?
        [delegate tokenFieldCell:cell displayStringForRepresentedObject:object] : [object description];
}
- (BOOL)tokenFieldCell:(id)cell characterAtIndex:(NSUInteger)index
    shouldTerminateString:(NSString *)string
{
    id<NSTokenFieldDelegate> delegate = self.delegate;
    return [delegate respondsToSelector:_cmd] ?
        [delegate tokenFieldCell:cell characterAtIndex:index shouldTerminateString:string] : YES;
}
- (NSArray *)tokenFieldCell:(id)cell shouldAddObjects:(NSArray *)objects atIndex:(NSUInteger)index
{
    id<NSTokenFieldDelegate> delegate = self.delegate;
    return [delegate respondsToSelector:_cmd] ?
        [delegate tokenFieldCell:cell shouldAddObjects:objects atIndex:index] : objects;
}
- (NSUInteger)tokenFieldCell:(id)cell styleForRepresentedObject:(id)object
{
    id<NSTokenFieldDelegate> delegate = self.delegate;
    return [delegate respondsToSelector:_cmd] ?
        [delegate tokenFieldCell:cell styleForRepresentedObject:object] : self.tokenStyle;
}
- (id)tokenFieldCell:(id)cell menuForRepresentedObject:(id)object
{
    id<NSTokenFieldDelegate> delegate = self.delegate;
    return [delegate respondsToSelector:_cmd] ?
        [delegate tokenFieldCell:cell menuForRepresentedObject:object] : nil;
}
- (BOOL)tokenFieldCell:(id)cell hasMenuForRepresentedObject:(id)object
{
    id<NSTokenFieldDelegate> delegate = self.delegate;
    return [delegate respondsToSelector:_cmd] ?
        [delegate tokenFieldCell:cell hasMenuForRepresentedObject:object] : NO;
}
@end
