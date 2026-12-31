// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
@class NSData;
typedef struct { char *data; int len; } NSPPDBuffer;
typedef struct { NSData *stream; char *currentPtr; char *endPtr; } NSPPDInputStream;
@interface NSPPDParse : NSObject {
@protected
    NSPPDInputStream inputStreamStack[17];
    NSPPDInputStream *input;
    id delegate;
    struct { char *data; int len; } argBuf, keyTran, argTran;
}
+ (id)typeToUnixName:(id)name;
+ (id)unixToTypeName:(id)name;
+ (id)availablePPDTypeFiles;
+ (id)findPPDFileName:(id)name;
- (id)delegate;
- (void)setDelegate:(id)value;
- (id)run;
- (signed char)getMoreInput;
- (id)growBuffer:(NSPPDBuffer *)buffer current:(char **)current end:(char **)end factor:(float)factor;
- (id)openInclude:(id)include;
- (signed char)parseKey:(signed char)key;
- (id)parseStream;
- (id)processKeyword:(char *)keyword option:(char *)option keyTran:(char *)keyTranslation arg:(char *)argument argTran:(char *)argTranslation quotedArg:(signed char)quoted;
- (id)readFromFile:(id)file;
- (id)startInputStream:(id)stream;
- (id)endInputStream;
@end
