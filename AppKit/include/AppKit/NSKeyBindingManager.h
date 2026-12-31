// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
@class NSDictionary, NSKeyBindingAtom;
@interface NSKeyBindingManager : NSObject {
@protected
    NSDictionary *_dict;
    id _atomArray;
    NSKeyBindingAtom *_argBinding;
    NSKeyBindingAtom *_quoteBinding;
    NSKeyBindingManager *_nextManager;
}
+ (void)cancel;
+ (id)_keyBindingMonitor;
+ (void)_setKeyBindingMonitor:(id)monitor;
+ (id)draggingKeyBindingManager;
+ (id)inputKeyBindingManager;
+ (void)interpretKeyEvents:(id)events sender:(id)sender;
+ (id)keyBindingManagerForClient:(id)client;
+ (long long)repeatCount;
+ (void)setRepeatCountForNextCommand:(long long)command;
+ (id)sharedKeyBindingManager;
- (instancetype)initWithDictionary:(NSDictionary *)dictionary;
- (NSDictionary *)dictionary;
- (void)setDictionary:(NSDictionary *)dictionary;
- (void)interpretEventAsText:(id)text forClient:(id)client;
- (void)_monitorKeyBinding:(unsigned short)binding flags:(unsigned long long)flags;
- (void)_setNextKeyBindingManager:(NSKeyBindingManager *)manager;
- (void)flushTextForClient:(id)client;
- (signed char)interpretEventAsCommand:(id)command forClient:(id)client;
- (void)interpretKeyEvents:(id)events forClient:(id)client;
- (void)setArgumentBinding:(id)binding;
- (void)setQuoteBinding:(id)binding;
@end
