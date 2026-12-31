// SPDX-License-Identifier: MIT
#import <AppKit/NSSpeechSynthesizer.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSNull.h>
#import <objc/runtime.h>
#include <math.h>

static char PearsSpeechSynthDelegateKey;

static NSMutableDictionary *PearsSpeechSynthState(NSSpeechSynthesizer *synthesizer)
{
    Ivar ivar = class_getInstanceVariable([NSSpeechSynthesizer class],
                                          "_privateNSSpeechSynthesizerVars");
    NSMutableDictionary *state = object_getIvar(synthesizer, ivar);
    if (state == nil) {
        state = [[NSMutableDictionary alloc] init];
        object_setIvar(synthesizer, ivar, state);
    }
    return state;
}

@implementation NSSpeechSynthesizer

+ (NSArray *)availableVoices { return @[]; }
+ (NSString *)defaultVoice { return nil; }
+ (NSDictionary *)attributesForVoice:(NSString *)voice { (void)voice; return nil; }
+ (NSDictionary *)voiceAttributesForVoice:(NSString *)voice { return [self attributesForVoice:voice]; }
+ (BOOL)isAnyApplicationSpeaking { return NO; }

- (instancetype)init { return [self initWithVoice:nil]; }

- (instancetype)initWithVoice:(NSString *)voice
{
    self = [super init];
    if (self != nil) {
        NSMutableDictionary *state = PearsSpeechSynthState(self);
        state[@"voice"] = voice ?: (id)[NSNull null];
        state[@"rate"] = @180.0f;
        state[@"volume"] = @1.0f;
        state[@"speaking"] = @NO;
        state[@"paused"] = @NO;
    }
    return self;
}

- (void)dealloc
{
    objc_setAssociatedObject(self, &PearsSpeechSynthDelegateKey, nil, OBJC_ASSOCIATION_ASSIGN);
}

- (id<NSSpeechSynthesizerDelegate>)delegate
{
    return objc_getAssociatedObject(self, &PearsSpeechSynthDelegateKey);
}

- (void)setDelegate:(id<NSSpeechSynthesizerDelegate>)delegate
{
    objc_setAssociatedObject(self, &PearsSpeechSynthDelegateKey, delegate,
                             OBJC_ASSOCIATION_ASSIGN);
}

- (BOOL)isSpeaking { return [PearsSpeechSynthState(self)[@"speaking"] boolValue]; }
- (NSString *)voice
{
    id value = PearsSpeechSynthState(self)[@"voice"];
    return value == [NSNull null] ? nil : value;
}
- (BOOL)setVoice:(NSString *)voice
{
    if (self.isSpeaking)
        return NO;
    PearsSpeechSynthState(self)[@"voice"] = voice ?: (id)[NSNull null];
    return YES;
}
- (float)rate { return [PearsSpeechSynthState(self)[@"rate"] floatValue]; }
- (void)setRate:(float)rate
{
    if (isfinite(rate) && rate > 0.0f)
        PearsSpeechSynthState(self)[@"rate"] = @(rate);
}
- (float)volume { return [PearsSpeechSynthState(self)[@"volume"] floatValue]; }
- (void)setVolume:(float)volume
{
    if (isfinite(volume))
        PearsSpeechSynthState(self)[@"volume"] = @(fminf(1.0f, fmaxf(0.0f, volume)));
}
- (BOOL)usesFeedbackWindow
{
    return [PearsSpeechSynthState(self)[@"feedback"] boolValue];
}
- (void)setUsesFeedbackWindow:(BOOL)window
{
    PearsSpeechSynthState(self)[@"feedback"] = @(window);
}
- (BOOL)startSpeakingString:(NSString *)string
{
    return [self startSpeakingString:string toURL:nil];
}
- (BOOL)startSpeakingString:(NSString *)string toURL:(NSURL *)url
{
    (void)url;
    if (![string isKindOfClass:[NSString class]] || string.length == 0 || self.isSpeaking)
        return NO;
    NSMutableDictionary *state = PearsSpeechSynthState(self);
    state[@"speaking"] = @YES;
    state[@"paused"] = @NO;
    state[@"text"] = [string copy];
    return YES;
}
- (void)pauseSpeakingAtBoundary:(NSSpeechBoundary)boundary
{
    (void)boundary;
    NSMutableDictionary *state = PearsSpeechSynthState(self);
    if ([state[@"speaking"] boolValue])
        state[@"paused"] = @YES;
}
- (void)continueSpeaking
{
    NSMutableDictionary *state = PearsSpeechSynthState(self);
    if ([state[@"speaking"] boolValue])
        state[@"paused"] = @NO;
}
- (void)stopSpeaking { [self stopSpeakingAtBoundary:NSSpeechImmediateBoundary]; }
- (void)stopSpeakingAtBoundary:(NSSpeechBoundary)boundary
{
    (void)boundary;
    NSMutableDictionary *state = PearsSpeechSynthState(self);
    if (![state[@"speaking"] boolValue])
        return;
    state[@"speaking"] = @NO;
    state[@"paused"] = @NO;
    [state removeObjectForKey:@"text"];
    id<NSSpeechSynthesizerDelegate> delegate = self.delegate;
    if ([delegate respondsToSelector:@selector(speechSynthesizer:didFinishSpeaking:)])
        [delegate speechSynthesizer:self didFinishSpeaking:NO];
}
- (NSString *)phonemesFromText:(NSString *)text { (void)text; return nil; }
- (id)objectForProperty:(NSString *)property error:(NSError **)error
{
    if (error != NULL) *error = nil;
    if (property == nil)
        return nil;
    return PearsSpeechSynthState(self)[property];
}
- (BOOL)setObject:(id)object forProperty:(NSString *)property error:(NSError **)error
{
    if (error != NULL) *error = nil;
    if (property == nil || object == nil)
        return NO;
    PearsSpeechSynthState(self)[property] = object;
    return YES;
}
@end
