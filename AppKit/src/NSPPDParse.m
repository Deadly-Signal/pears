// SPDX-License-Identifier: MIT
#import <AppKit/NSPPDParse.h>
#import <Foundation/NSData.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSString.h>
#import <Foundation/NSCharacterSet.h>
#include <limits.h>
#include <math.h>
#include <stdint.h>
#include <stdlib.h>

@implementation NSPPDParse
- (instancetype)init
{
    self = [super init];
    if (self != nil) input = inputStreamStack;
    return self;
}
- (id)delegate { return delegate; }
- (void)setDelegate:(id)value { delegate = value; }
+ (id)typeToUnixName:(id)name { return name; }
+ (id)unixToTypeName:(id)name { return name; }
+ (id)availablePPDTypeFiles
{
    // No PPD filesystem service is provided by the current print backend.
    return [NSArray array];
}
+ (id)findPPDFileName:(id)name { (void)name; return nil; }
- (id)startInputStream:(id)stream
{
    if (stream == nil || input >= inputStreamStack + 16) return nil;
    NSData *data = [stream isKindOfClass:[NSData class]] ? stream : nil;
    if (data == nil) return nil;
    input++;
    input->stream = data;
    input->currentPtr = (char *)data.bytes;
    input->endPtr = input->currentPtr + data.length;
    return self;
}
- (id)endInputStream
{
    if (input <= inputStreamStack) return nil;
    input->stream = nil;
    input->currentPtr = input->endPtr = NULL;
    input--;
    return self;
}
- (signed char)getMoreInput { return input != NULL && input->currentPtr < input->endPtr; }
- (id)growBuffer:(NSPPDBuffer *)buffer current:(char **)current end:(char **)end factor:(float)factor
{
    if (buffer == NULL || current == NULL || end == NULL ||
        buffer->len < 0 || *current == NULL || *end == NULL)
        return nil;
    size_t oldCapacity = (size_t)buffer->len;
    uintptr_t base = (uintptr_t)buffer->data;
    uintptr_t cursor = (uintptr_t)*current;
    uintptr_t limit = (uintptr_t)*end;
    if (buffer->data == NULL || cursor < base || limit < cursor ||
        cursor - base > oldCapacity || limit - base > oldCapacity ||
        oldCapacity >= (size_t)INT_MAX)
        return nil;
    double growth = isfinite(factor) && factor > 1.0f ? factor : 2.0;
    size_t newCapacity = oldCapacity == 0 ? 64 : oldCapacity;
    if (oldCapacity != 0) {
        double proposed = ceil((double)oldCapacity * growth);
        if (proposed > INT_MAX)
            proposed = INT_MAX;
        if (proposed <= (double)oldCapacity)
            proposed = (double)oldCapacity + 1.0;
        newCapacity = (size_t)proposed;
    }
    if (newCapacity > (size_t)INT_MAX)
        newCapacity = (size_t)INT_MAX;
    char *grown = realloc(buffer->data, newCapacity);
    if (grown == NULL)
        return nil;
    buffer->data = grown;
    buffer->len = (int)newCapacity;
    *current = grown + (cursor - base);
    *end = grown + (limit - base);
    return self;
}
- (id)openInclude:(id)include {
    // Include resolution requires the unavailable print-backend file service.
    (void)include;
    return nil;
}
- (signed char)parseKey:(signed char)key { (void)key; return 0; }
- (id)processKeyword:(char *)keyword option:(char *)option keyTran:(char *)keyTranslation arg:(char *)argument argTran:(char *)argTranslation quotedArg:(signed char)quoted
{
    (void)keyword; (void)option; (void)keyTranslation; (void)argument; (void)argTranslation; (void)quoted;
    return nil;
}
- (id)parseStream
{
    NSMutableDictionary *result = [NSMutableDictionary dictionary];
    NSMutableString *logicalLine = [NSMutableString string];
    while ([self getMoreInput]) {
        char *lineStart = input->currentPtr;
        while (input->currentPtr < input->endPtr && *input->currentPtr != '\n') input->currentPtr++;
        NSUInteger length = (NSUInteger)(input->currentPtr - lineStart);
        if (input->currentPtr < input->endPtr) input->currentPtr++;
        if (length > 0 && lineStart[length - 1] == '\r') length--;
        NSString *line = [[NSString alloc] initWithBytes:lineStart length:length encoding:NSUTF8StringEncoding];
        if (line == nil) continue;
        NSUInteger lineLength = line.length;
        BOOL continued = lineLength > 0 && [line characterAtIndex:lineLength - 1] == '\\';
        if (continued) line = [line substringToIndex:lineLength - 1];
        [logicalLine appendString:line];
        if (continued) continue;

        NSString *record = [logicalLine copy];
        [logicalLine setString:@""];
        if (![record hasPrefix:@"*"] || [record hasPrefix:@"*%"]) continue;
        NSUInteger colon = NSNotFound;
        BOOL quoted = NO, escaped = NO;
        for (NSUInteger index = 1; index < record.length; index++) {
            unichar character = [record characterAtIndex:index];
            if (escaped) { escaped = NO; continue; }
            if (character == '\\') { escaped = YES; continue; }
            if (character == '"') quoted = !quoted;
            else if (character == ':' && !quoted) { colon = index; break; }
        }
        if (colon == NSNotFound) {
            NSRange relativeSeparator = [[record substringFromIndex:1]
                rangeOfCharacterFromSet:[NSCharacterSet whitespaceCharacterSet]];
            NSRange separator = relativeSeparator.location == NSNotFound ? relativeSeparator :
                NSMakeRange(relativeSeparator.location + 1, relativeSeparator.length);
            if (separator.location != NSNotFound) {
                NSString *key = [record substringWithRange:
                    NSMakeRange(1, separator.location - 1)];
                NSString *value = [[record substringFromIndex:NSMaxRange(separator)]
                    stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
                if (key.length != 0) [result setObject:value forKey:key];
            }
            continue;
        }
        NSString *header = [[record substringWithRange:NSMakeRange(1, colon - 1)]
            stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
        NSString *value = [[record substringFromIndex:colon + 1]
            stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
        if (header.length == 0) continue;
        if ([value hasPrefix:@"\""] && value.length >= 2) {
            NSMutableString *unquoted = [NSMutableString string];
            BOOL valueEscape = NO;
            for (NSUInteger index = 1; index < value.length; index++) {
                unichar character = [value characterAtIndex:index];
                if (valueEscape) {
                    [unquoted appendFormat:@"%C", character];
                    valueEscape = NO;
                } else if (character == '\\') valueEscape = YES;
                else if (character == '"') break;
                else [unquoted appendFormat:@"%C", character];
            }
            value = unquoted;
        }

        NSRange separator = [header rangeOfCharacterFromSet:
            [NSCharacterSet whitespaceCharacterSet]];
        NSString *key = separator.location == NSNotFound ? header :
            [header substringToIndex:separator.location];
        NSString *argument = separator.location == NSNotFound ? @"" :
            [[header substringFromIndex:NSMaxRange(separator)]
                stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
        if ([key hasPrefix:@"*"]) key = [key substringFromIndex:1];
        if (key.length == 0) continue;
        if (argument.length == 0) {
            [result setObject:value forKey:key];
        } else {
            id existing = [result objectForKey:key];
            NSMutableDictionary *choices;
            if ([existing isKindOfClass:[NSMutableDictionary class]]) choices = existing;
            else {
                choices = [NSMutableDictionary dictionary];
                if (existing != nil) [choices setObject:existing forKey:@"value"];
                [result setObject:choices forKey:key];
            }
            NSRange labelSeparator = [argument rangeOfString:@"/"];
            NSString *choice = labelSeparator.location == NSNotFound ? argument :
                [argument substringToIndex:labelSeparator.location];
            if (choice.length != 0) [choices setObject:value forKey:choice];
        }
    }
    return result;
}
- (id)run { return [self parseStream]; }
- (id)readFromFile:(id)file { return [self startInputStream:file] == nil ? nil : [self run]; }
@end
