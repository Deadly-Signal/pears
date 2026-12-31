// SPDX-License-Identifier: MIT
#import <AppKit/NSDocumentCustomConfirmationDialogSettings.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSNull.h>

@implementation NSDocumentCustomConfirmationDialogSettings
- (instancetype)init
{
    if ((self = [super init])) {
        title = [@"" copy];
        explanation = [@"" copy];
        buttons = @[];
    }
    return self;
}
- (void)setTitle:(NSString *)value { title = [value copy] ?: @""; }
- (NSString *)title { return title ?: @""; }
- (void)setExplanation:(NSString *)value { explanation = [value copy] ?: @""; }
- (NSString *)explanation { return explanation ?: @""; }
- (NSArray *)buttons { return buttons ?: @[]; }
- (void)addButtonWithTitle:(NSString *)value action:(void (^)(void))action
{
    NSDictionary *entry = @{ @"title": [value copy] ?: @"",
                             @"action": action ? [action copy] : (id)[NSNull null] };
    buttons = [(buttons ?: @[]) arrayByAddingObject:entry];
}
@end
