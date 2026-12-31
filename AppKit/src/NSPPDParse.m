// SPDX-License-Identifier: MIT
#import <AppKit/NSPPDParse.h>
#import <Foundation/NSData.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSString.h>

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
    // TODO: Enumerate installed PPD type files once the printing filesystem API exists.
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
    (void)buffer; (void)current; (void)end; (void)factor;
    return nil;
}
- (id)openInclude:(id)include { (void)include; return nil; }
- (signed char)parseKey:(signed char)key { (void)key; return 0; }
- (id)processKeyword:(char *)keyword option:(char *)option keyTran:(char *)keyTranslation arg:(char *)argument argTran:(char *)argTranslation quotedArg:(signed char)quoted
{
    (void)keyword; (void)option; (void)keyTranslation; (void)argument; (void)argTranslation; (void)quoted;
    return nil;
}
- (id)parseStream
{
    // TODO: Complete PPD continuation, translation, include, and quoted-value grammar.
    NSMutableDictionary *result = [NSMutableDictionary dictionary];
    while ([self getMoreInput]) {
        char *lineStart = input->currentPtr;
        while (input->currentPtr < input->endPtr && *input->currentPtr != '\n') input->currentPtr++;
        NSUInteger length = (NSUInteger)(input->currentPtr - lineStart);
        if (input->currentPtr < input->endPtr) input->currentPtr++;
        if (length == 0 || lineStart[0] != '*') continue;
        NSString *line = [[NSString alloc] initWithBytes:lineStart length:length encoding:NSUTF8StringEncoding];
        NSArray *parts = [line componentsSeparatedByString:@" "];
        if (parts.count > 1) {
            NSString *key = [parts[0] substringFromIndex:1];
            NSString *value = [[parts subarrayWithRange:NSMakeRange(1, parts.count - 1)] componentsJoinedByString:@" "];
            if (key.length != 0) [result setObject:value forKey:key];
        }
    }
    return result;
}
- (id)run { return [self parseStream]; }
- (id)readFromFile:(id)file { return [self startInputStream:file] == nil ? nil : [self run]; }
@end
