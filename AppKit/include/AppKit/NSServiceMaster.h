// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>

@class NSMutableDictionary;
@class NSArray;
@class NSDate;
@protocol NSServiceMasterProto <NSObject>
@end

@interface NSServiceMaster : NSObject <NSServiceMasterProto> {
@private
    NSMutableDictionary *_localObjects;
    id _reserved;
    struct { unsigned int serviceVendingIsActive:1; unsigned int reserved:31; } _serviceFlags;
}
+ (id)sharedServiceMaster;
+ (id)copyServiceForAppIdentifier:(id)identifier messageName:(id)name;
+ (id)copyServiceForUUID:(id)uuid;
+ (id)internalRunService:(id)service pboard:(id)pboard flags:(unsigned long long)flags cancelledHint:(const char *)hint;
+ (id)internalRunService:(id)service pboard:(id)pboard requestingApp:(id)app flags:(unsigned long long)flags cancelledHint:(const char *)hint;
- (id)serviceListener;
- (void)registerObject:(id)object withServicePath:(id)path;
- (id)objectForServicePath:(id)path;
- (NSArray *)registeredServiceObjects;
- (id)objectForServicePath:(id)path app:(id)app doLaunch:(signed char)launch limitDate:(NSDate *)date;
- (id)objectForServicePath:(id)path app:(id)app doLaunch:(signed char)launch limitDate:(NSDate *)date basePortName:(id)name;
- (void)unregisterObjectWithServicePath:(id)path;
@end
