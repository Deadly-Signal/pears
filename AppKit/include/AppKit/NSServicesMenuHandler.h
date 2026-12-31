// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
@class NSArray;
@class NSDictionary;
@class NSError;
@class NSMenu;
@class NSPasteboard;
@interface NSServicesMenuHandler : NSObject
+ (signed char)_performServiceFromDictionary:(NSDictionary *)dictionary withPasteboard:(NSPasteboard *)pasteboard;
+ (signed char)_performServiceFromEntry:(id)entry withPasteboard:(NSPasteboard *)pasteboard withRequestor:(id)requestor withInvocationSourceType:(unsigned long long)type;
+ (signed char)_performServiceWithoutAlternatesFromEntry:(id)entry withPasteboard:(NSPasteboard *)pasteboard withRequestor:(id)requestor withInvocationSourceType:(unsigned long long)type;
+ (void)_configureServicesMenu:(NSMenu *)menu;
+ (void)registerServicesMenuSendTypes:(NSArray *)sendTypes returnTypes:(NSArray *)returnTypes;
+ (signed char)worksWhenModal;
+ (signed char)attemptRecoveryFromError:(NSError *)error optionIndex:(unsigned long long)index;
@end
