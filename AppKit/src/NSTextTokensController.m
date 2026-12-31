// SPDX-License-Identifier: MIT
#import <AppKit/NSTextTokensController.h>
#import <AppKit/NSTextToken.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>
#import <objc/runtime.h>

static char NSTextTokensControllerStateKey;

@implementation NSTextTokensController
- (NSMutableDictionary *)_state
{
    NSMutableDictionary *state = objc_getAssociatedObject(self, &NSTextTokensControllerStateKey);
    if (state == nil) {
        state = [NSMutableDictionary dictionary];
        state[@"tokens"] = @[];
        state[@"text"] = @"";
        objc_setAssociatedObject(self, &NSTextTokensControllerStateKey, state,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return state;
}
- (NSArray *)tokens { return [self _state][@"tokens"]; }
- (void)setTokens:(NSArray *)value { [self _state][@"tokens"] = value ?: @[]; }
- (NSString *)untokenizedText { return [self _state][@"text"]; }
- (void)setUntokenizedText:(NSString *)value { [self _state][@"text"] = value ?: @""; }
- (void)replaceUntokenizedTextWithToken:(NSTextToken *)token
{
    // TODO: Match the private editor insertion/deletion semantics for token replacement.
    if (token == nil) return;
    self.tokens = [self.tokens arrayByAddingObject:token];
    self.untokenizedText = @"";
}
@end
