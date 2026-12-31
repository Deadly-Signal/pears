// SPDX-License-Identifier: MIT
#import <AppKit/NSUIHeartBeat.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSMutableSet.h>
#import <Foundation/NSTimer.h>
#import <Foundation/NSDate.h>
#import <limits.h>

static NSUIHeartBeat *PearsHeartBeat;
static double PearsHeartBeatCycle = 1.0 / 60.0;

@implementation NSUIHeartBeat
+ (instancetype)sharedHeartBeat
{
    @synchronized(self) {
        if (!PearsHeartBeat) PearsHeartBeat = [[self alloc] init];
        return PearsHeartBeat;
    }
}
+ (double)heartBeatCycle { @synchronized(self) { return PearsHeartBeatCycle; } }
+ (void)setHeartBeatCycle:(double)cycle
{
    if (cycle <= 0.0) return;
    @synchronized(self) { PearsHeartBeatCycle = cycle; [PearsHeartBeat updateHeartBeatState]; }
}
+ (BOOL)isHeartBeatThread
{
    // TODO: Track the timer's dispatch thread when the run-loop scheduler is connected.
    return NO;
}
- (instancetype)init
{
    self = [super init];
    if (self) { _clients = [[NSMutableSet alloc] init]; _birthDate = NSDate.timeIntervalSinceReferenceDate; _hbFlags._sessionIsActive = 1; }
    return self;
}
- (double)birthDate { return _birthDate; }
- (void)addHeartBeatView:(id)view { if (view) [_clients addObject:view]; [self updateHeartBeatState]; }
- (void)removeHeartBeatView:(id)view { if (view) [_clients removeObject:view]; [self updateHeartBeatState]; }
- (void)disableHeartBeating { if (_disableCount < USHRT_MAX) _disableCount++; [self updateHeartBeatState]; }
- (void)reenableHeartBeating:(BOOL)beating { (void)beating; if (_disableCount) _disableCount--; [self updateHeartBeatState]; }
- (void)updateHeartBeatState
{
    BOOL shouldRun = _clients.count != 0 && _disableCount == 0 && _hbFlags._sessionIsActive;
    if (shouldRun && !_heartBeatTimer)
        _heartBeatTimer = [NSTimer scheduledTimerWithTimeInterval:[[self class] heartBeatCycle] target:self selector:@selector(_heartBeatViews) userInfo:@{} repeats:YES];
    else if (!shouldRun && _heartBeatTimer) { [_heartBeatTimer invalidate]; _heartBeatTimer = nil; }
}
- (void)_heartBeatViews
{
    _lastDate = _currentDate;
    _currentDate = NSDate.timeIntervalSinceReferenceDate;
    for (id client in [_clients allObjects]) {
        SEL selector = @selector(heartBeat:);
        if ([client respondsToSelector:selector]) {
            IMP implementation = [client methodForSelector:selector];
            ((void (*)(id, SEL, id))implementation)(client, selector, @(_currentDate));
        }
    }
}
@end
