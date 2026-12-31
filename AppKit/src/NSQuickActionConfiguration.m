// SPDX-License-Identifier: MIT
#import <AppKit/NSQuickActionConfiguration.h>
#import <AppKit/NSQuickAction.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSMapTable.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>

@implementation _NSQuickActionConfiguration
- (instancetype)init { return [self initWithPresentation:nil]; }
- (instancetype)initWithPresentation:(id)presentation {
    self = [super init];
    if (self) {
        _presentation = presentation;
        _indexByIdentifier = [[NSDictionary alloc] init];
        _activePreferences = [NSMapTable strongToStrongObjectsMapTable];
    }
    return self;
}
- (void)setOrderedQuickActions:(NSArray *)actions {
    NSMutableDictionary *indices = [NSMutableDictionary dictionary];
    NSUInteger index = 0;
    for (id action in actions) {
        NSString *identifier = [action respondsToSelector:@selector(identifier)] ? [(_NSQuickAction *)action identifier] : nil;
        if (identifier != nil) [indices setObject:@(index) forKey:identifier];
        index++;
    }
    _indexByIdentifier = [indices copy];
}
- (void)setActive:(signed char)active forQuickAction:(id)action {
    NSString *identifier = [action respondsToSelector:@selector(identifier)] ? [action identifier] : nil;
    if (identifier != nil) [_activePreferences setObject:@(active != 0) forKey:identifier];
}
// TODO: Persist ordering and active preferences through the presentation's preferences domain.
- (void)save {}
@end
