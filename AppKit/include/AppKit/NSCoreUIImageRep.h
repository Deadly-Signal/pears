// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSImageRep.h>
@class NSCoder;
@interface NSCoreUIImageRep : NSImageRep {
@private
    struct __CFDictionary *_coreUIImageOptions;
    struct __CFString *_cocoaName;
    signed char _template;
}
+ (instancetype)imageRepWithCocoaName:(id)name;
- (instancetype)initWithCocoaName:(id)name;
- (instancetype)initWithCoreUIDrawOptions:(struct __CFDictionary *)options size:(NSSize)size;
@property (readonly) struct __CFDictionary *coreUIDrawOptions;
@property (getter=isTemplate) signed char template;
- (BOOL)draw;
@end
