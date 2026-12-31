// SPDX-License-Identifier: MIT
#import <AppKit/NSAccessibilityCustom.h>
#import <Foundation/NSNumber.h>

static id PearsMockAccessibilitySendObject(id target, SEL selector)
{
    if (target == nil || ![target respondsToSelector:selector])
        return nil;
    id (*implementation)(id, SEL) =
        (id (*)(id, SEL))[target methodForSelector:selector];
    return implementation(target, selector);
}

@implementation NSAccessibilityMockUIElement
+ (instancetype)elementWithRole:(NSString *)role parent:(id)parent
{
    return [[self alloc] initWithRole:role parent:parent];
}
+ (instancetype)elementWithRole:(NSString *)role subrole:(NSString *)subrole parent:(id)parent
{
    return [[self alloc] initWithRole:role subrole:subrole parent:parent];
}
- (instancetype)initWithRole:(NSString *)role parent:(id)parent
{
    return [self initWithRole:role subrole:nil parent:parent];
}
- (instancetype)initWithRole:(NSString *)role subrole:(NSString *)subrole parent:(id)parent
{
    if ((self = [super init])) { _role = [role copy]; _subrole = [subrole copy]; _parent = parent; }
    return self;
}
- (NSArray *)accessibilityAttributeNames
{
    return @[@"AXRole", @"AXSubrole", @"AXParent", @"AXPosition", @"AXSize",
             @"AXFrame", @"AXLabel", @"AXTitle", @"AXValue", @"AXChildren",
             @"AXRoleDescription", @"AXHelp", @"AXFocused", @"AXSelected",
             @"AXEnabled", @"AXWindow", @"AXTopLevelUIElement",
             @"AXIdentifier", @"AXCustomActions", @"AXCustomRotors"];
}
- (id)accessibilityAttributeValue:(NSString *)attribute
{
    if ([attribute isEqualToString:@"AXRole"]) return _role;
    if ([attribute isEqualToString:@"AXSubrole"]) return _subrole;
    if ([attribute isEqualToString:@"AXParent"]) return _parent;
    if ([attribute isEqualToString:@"AXPosition"])
        return [NSValue valueWithPoint:self.accessibilityFrame.origin];
    if ([attribute isEqualToString:@"AXSize"])
        return [NSValue valueWithSize:self.accessibilityFrame.size];
    if ([attribute isEqualToString:@"AXFrame"])
        return [NSValue valueWithRect:self.accessibilityFrame];
    if ([attribute isEqualToString:@"AXLabel"]) return self.accessibilityLabel;
    if ([attribute isEqualToString:@"AXTitle"]) return self.accessibilityTitle;
    if ([attribute isEqualToString:@"AXValue"]) return self.accessibilityValue;
    if ([attribute isEqualToString:@"AXChildren"]) return self.accessibilityChildren ?: @[];
    if ([attribute isEqualToString:@"AXRoleDescription"])
        return NSAccessibilityRoleDescription(_role, _subrole);
    if ([attribute isEqualToString:@"AXHelp"]) return self.accessibilityHelp;
    if ([attribute isEqualToString:@"AXFocused"]) return @(self.isAccessibilityFocused);
    if ([attribute isEqualToString:@"AXSelected"]) return @(self.isAccessibilitySelected);
    if ([attribute isEqualToString:@"AXEnabled"]) return @YES;
    if ([attribute isEqualToString:@"AXWindow"])
        return PearsMockAccessibilitySendObject(
            self.accessibilityParent, @selector(accessibilityWindow));
    if ([attribute isEqualToString:@"AXTopLevelUIElement"])
        return PearsMockAccessibilitySendObject(
            self.accessibilityParent, @selector(accessibilityTopLevelUIElement))
            ?: _parent;
    if ([attribute isEqualToString:@"AXIdentifier"])
        return [self respondsToSelector:@selector(accessibilityIdentifier)]
            ? [self performSelector:@selector(accessibilityIdentifier)] : nil;
    if ([attribute isEqualToString:@"AXCustomActions"])
        return [self respondsToSelector:@selector(accessibilityCustomActions)]
            ? [self performSelector:@selector(accessibilityCustomActions)] : @[];
    if ([attribute isEqualToString:@"AXCustomRotors"])
        return self.accessibilityCustomRotors ?: @[];
    return nil;
}
- (NSArray *)accessibilityActionNames
{
    NSMutableArray *actions = [NSMutableArray array];
    for (NSString *name in @[@"accessibilityPerformPress",
                             @"accessibilityPerformConfirm",
                             @"accessibilityPerformRaise",
                             @"accessibilityPerformShowMenu",
                             @"accessibilityPerformIncrement",
                             @"accessibilityPerformDecrement"]) {
        if ([self respondsToSelector:NSSelectorFromString(name)])
            [actions addObject:name];
    }
    return actions;
}
- (NSString *)accessibilityActionDescription:(NSString *)action { (void)action; return nil; }
- (void)accessibilityPerformAction:(NSString *)action
{
    SEL selector = NSSelectorFromString(action);
    if ([self respondsToSelector:selector]) {
        signed char (*perform)(id, SEL) =
            (signed char (*)(id, SEL))[self methodForSelector:selector];
        (void)perform(self, selector);
    }
}
- (signed char)accessibilityIsIgnored { return 0; }
@end
