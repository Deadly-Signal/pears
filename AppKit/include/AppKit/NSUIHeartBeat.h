// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
@class NSMutableSet, NSTimer;
@interface NSUIHeartBeat : NSObject {
@private
    double _currentDate, _birthDate, _lastDate;
    NSMutableSet *_clients;
    NSTimer *_heartBeatTimer;
    unsigned short _disableCount;
    struct { unsigned int _sessionIsActive:1; unsigned int _reserved:31; } _hbFlags;
}
+ (instancetype)sharedHeartBeat;
+ (double)heartBeatCycle;
+ (void)setHeartBeatCycle:(double)cycle;
+ (BOOL)isHeartBeatThread;
- (void)addHeartBeatView:(id)view;
- (void)removeHeartBeatView:(id)view;
- (void)disableHeartBeating;
- (void)reenableHeartBeating:(BOOL)beating;
- (void)updateHeartBeatState;
- (double)birthDate;
@end
