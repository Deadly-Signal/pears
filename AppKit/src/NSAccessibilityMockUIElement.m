// SPDX-License-Identifier: MIT
#import <AppKit/NSAccessibilityCustom.h>
#import <Foundation/NSNumber.h>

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
             @"AXChildren", @"AXRoleDescription", @"AXHelp", @"AXFocused"];
}
- (id)accessibilityAttributeValue:(NSString *)attribute
{
    if ([attribute isEqualToString:@"AXRole"]) return _role;
    if ([attribute isEqualToString:@"AXSubrole"]) return _subrole;
    if ([attribute isEqualToString:@"AXParent"]) return _parent;
    if ([attribute isEqualToString:@"AXPosition"]) return [NSValue valueWithPoint:self.accessibilityFrame.origin];
    if ([attribute isEqualToString:@"AXSize"]) return [NSValue valueWithSize:self.accessibilityFrame.size];
    if ([attribute isEqualToString:@"AXChildren"]) return self.accessibilityChildren ?: @[];
    if ([attribute isEqualToString:@"AXRoleDescription"])
        return NSAccessibilityRoleDescription(_role, _subrole);
    if ([attribute isEqualToString:@"AXHelp"]) return self.accessibilityHelp;
    if ([attribute isEqualToString:@"AXFocused"]) return @(self.isAccessibilityFocused);
    return nil;
}
- (NSArray *)accessibilityActionNames { return @[]; }
- (NSString *)accessibilityActionDescription:(NSString *)action { (void)action; return nil; }
- (void)accessibilityPerformAction:(NSString *)action { (void)action; }
- (signed char)accessibilityIsIgnored { return 0; }
@end
