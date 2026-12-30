// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSString.h>
#import <Foundation/NSURL.h>
#import <Foundation/NSData.h>

@class NSCoder;
@class NSPasteboard;
@protocol NSSoundDelegate;

@interface NSSound : NSObject <NSCopying, NSSecureCoding> {
@private
    __weak id<NSSoundDelegate> _delegate;
    NSString *_name;
    NSURL *_url;
    NSData *_data;
    id _engine;
    NSString *_deviceUID;
    NSArray *_channelMapping;
    struct {
        unsigned int shouldLoop : 1;
        unsigned int isPlaying : 1;
        unsigned int delegateWantsComplete : 1;
        unsigned int skipRegisterSoundName : 1;
        unsigned int archivingBehavior : 2;
        unsigned int reserved : 26;
    } _flags;
    unsigned int _systemSoundID;
    float _volume;
}

+ (instancetype)soundNamed:(NSString *)name;
+ (BOOL)supportsSecureCoding;
- (instancetype)init;
- (instancetype)initWithContentsOfFile:(NSString *)path byReference:(BOOL)byReference;
- (instancetype)initWithContentsOfURL:(NSURL *)url byReference:(BOOL)byReference;
- (instancetype)initWithData:(NSData *)data;

@property (readonly, copy) NSString *name;
@property (weak) id<NSSoundDelegate> delegate;
@property (readonly, getter=isPlaying) signed char playing;
@property (readonly) double duration;
@property float volume;
@property double currentTime;
@property signed char loops;
@property (copy) NSString *playbackDeviceIdentifier;

- (signed char)play;
- (signed char)pause;
- (signed char)resume;
- (signed char)stop;
- (void)soundEngineDidFinishPlaying:(id)engine;
- (void)setCurrentTime:(double)time;
- (void)encodeWithCoder:(NSCoder *)coder;
- (instancetype)initWithCoder:(NSCoder *)coder;
@end

@protocol NSSoundDelegate <NSObject>
@optional
- (void)sound:(NSSound *)sound didFinishPlaying:(BOOL)finished;
@end
