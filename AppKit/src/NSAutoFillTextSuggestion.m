// SPDX-License-Identifier: MIT
#import <AppKit/NSAutoFillTextSuggestion.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSString.h>

@implementation NSAutoFillTextSuggestion
+ (instancetype)autoFillSuggestionWithContents:(NSDictionary *)contents
{ return [[self alloc] initWithContents:contents]; }
- (instancetype)initWithContents:(NSDictionary *)contents
{ self = [super init]; if (self) _contents = [(contents ?: @{}) copy]; return self; }
- (NSDictionary *)contents { return _contents; }
- (NSString *)string { id value = _contents[@"string"] ?: _contents[@"text"]; return [value isKindOfClass:[NSString class]] ? value : nil; }
- (NSString *)displayString { id value = _contents[@"displayString"] ?: self.string; return [value isKindOfClass:[NSString class]] ? value : nil; }
- (NSString *)inputTextRepresentation { id value = _contents[@"inputTextRepresentation"] ?: self.string; return [value isKindOfClass:[NSString class]] ? value : nil; }
- (BOOL)isValid
{
    NSString *input = self.inputTextRepresentation;
    NSString *display = self.displayString;
    return input.length != 0 && display.length != 0;
}
@end
