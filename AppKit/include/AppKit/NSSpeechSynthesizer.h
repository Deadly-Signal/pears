// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSString.h>
#import <Foundation/NSURL.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSRange.h>

@protocol NSSpeechSynthesizerDelegate;
@class NSError;

typedef NS_ENUM(NSUInteger, NSSpeechBoundary) {
    NSSpeechImmediateBoundary = 0,
    NSSpeechWordBoundary = 1
};

@interface NSSpeechSynthesizer : NSObject {
@private
    id _privateNSSpeechSynthesizerVars;
}
+ (NSArray *)availableVoices;
+ (NSDictionary *)attributesForVoice:(NSString *)voice;
+ (NSDictionary *)voiceAttributesForVoice:(NSString *)voice;
+ (NSString *)defaultVoice;
+ (BOOL)isAnyApplicationSpeaking;
- (instancetype)init;
- (instancetype)initWithVoice:(NSString *)voice;
@property (readonly, getter=isSpeaking) BOOL speaking;
@property (weak) id<NSSpeechSynthesizerDelegate> delegate;
@property float rate;
@property float volume;
@property BOOL usesFeedbackWindow;
@property (readonly, copy) NSString *voice;
- (BOOL)setVoice:(NSString *)voice;
- (BOOL)startSpeakingString:(NSString *)string;
- (BOOL)startSpeakingString:(NSString *)string toURL:(NSURL *)url;
- (void)pauseSpeakingAtBoundary:(NSSpeechBoundary)boundary;
- (void)continueSpeaking;
- (void)stopSpeaking;
- (void)stopSpeakingAtBoundary:(NSSpeechBoundary)boundary;
- (NSString *)phonemesFromText:(NSString *)text;
- (id)objectForProperty:(NSString *)property error:(NSError **)error;
- (BOOL)setObject:(id)object forProperty:(NSString *)property error:(NSError **)error;
@end

@protocol NSSpeechSynthesizerDelegate <NSObject>
@optional
- (void)speechSynthesizer:(NSSpeechSynthesizer *)sender didFinishSpeaking:(BOOL)finished;
- (void)speechSynthesizer:(NSSpeechSynthesizer *)sender willSpeakWord:(NSRange)word ofString:(NSString *)string;
- (void)speechSynthesizer:(NSSpeechSynthesizer *)sender willSpeakPhoneme:(short)phonemeOpcode;
@end
