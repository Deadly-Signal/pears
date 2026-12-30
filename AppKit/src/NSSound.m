// SPDX-License-Identifier: MIT
#import <AppKit/NSSound.h>
#import <Foundation/NSFileManager.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSCoder.h>
#import <objc/runtime.h>
#include <math.h>

static char PearsSoundClockKey;
static char PearsSoundPausedKey;

static double PearsSoundClock(NSSound *sound)
{
    NSNumber *clock = objc_getAssociatedObject(sound, &PearsSoundClockKey);
    return clock == nil ? 0.0 : clock.doubleValue;
}

static void PearsSoundSetClock(NSSound *sound, double value)
{
    objc_setAssociatedObject(sound, &PearsSoundClockKey, @(value),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static BOOL PearsSoundPaused(NSSound *sound)
{
    return [objc_getAssociatedObject(sound, &PearsSoundPausedKey) boolValue];
}

static void PearsSoundSetPaused(NSSound *sound, BOOL paused)
{
    objc_setAssociatedObject(sound, &PearsSoundPausedKey, @(paused),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

@implementation NSSound

+ (BOOL)supportsSecureCoding { return YES; }

+ (instancetype)soundNamed:(NSString *)name
{
    if (name.length == 0)
        return nil;
    NSSound *sound = [[self alloc] init];
    sound->_name = [name copy];
    sound->_flags.skipRegisterSoundName = 1;
    return sound;
}

- (instancetype)init
{
    self = [super init];
    if (self != nil)
        _volume = 1.0f;
    return self;
}

- (instancetype)initWithContentsOfFile:(NSString *)path byReference:(BOOL)byReference
{
    if (path.length == 0)
        return nil;
    NSURL *url = [NSURL fileURLWithPath:path];
    self = [self initWithContentsOfURL:url byReference:byReference];
    if (self != nil)
        _name = [path.lastPathComponent copy];
    return self;
}

- (instancetype)initWithContentsOfURL:(NSURL *)url byReference:(BOOL)byReference
{
    (void)byReference;
    if (url == nil || !url.isFileURL)
        return nil;
    NSData *data = [NSData dataWithContentsOfURL:url];
    if (data == nil)
        return nil;
    self = [self initWithData:data];
    if (self != nil) {
        _url = [url copy];
        _name = [url.lastPathComponent copy];
    }
    return self;
}

- (instancetype)initWithData:(NSData *)data
{
    if (data == nil)
        return nil;
    self = [self init];
    if (self != nil)
        _data = [data copy];
    return self;
}

- (NSString *)name { return _name; }
- (id<NSSoundDelegate>)delegate { return _delegate; }
- (void)setDelegate:(id<NSSoundDelegate>)delegate { _delegate = delegate; }
- (signed char)isPlaying { return (signed char)(_flags.isPlaying != 0); }
- (double)duration { return 0.0; }

- (float)volume { return _volume; }
- (void)setVolume:(float)volume
{
    // Tahoe's ordered comparisons map NaN and positive infinity to zero.
    if (!(volume <= 1.0f))
        _volume = 0.0f;
    else if (volume < 0.0f)
        _volume = 0.0f;
    else
        _volume = volume;
}

- (signed char)loops { return (signed char)(_flags.shouldLoop != 0); }
- (void)setLoops:(signed char)loops { _flags.shouldLoop = loops != 0; }

- (NSString *)playbackDeviceIdentifier { return _deviceUID; }
- (void)setPlaybackDeviceIdentifier:(NSString *)identifier
{
    _deviceUID = [identifier copy];
}

- (double)currentTime
{
    return PearsSoundClock(self);
}

- (void)setCurrentTime:(double)time
{
    if (isfinite(time) && time >= 0.0)
        PearsSoundSetClock(self, time);
}

- (signed char)play
{
    if (_flags.isPlaying)
        return 0;
    _flags.isPlaying = 1;
    PearsSoundSetPaused(self, NO);
    return 1;
}

- (signed char)pause
{
    if (!_flags.isPlaying || PearsSoundPaused(self))
        return 0;
    PearsSoundSetPaused(self, YES);
    return 1;
}

- (signed char)resume
{
    if (!_flags.isPlaying || !PearsSoundPaused(self))
        return 0;
    PearsSoundSetPaused(self, NO);
    return 1;
}

- (signed char)stop
{
    if (!_flags.isPlaying)
        return 0;
    _flags.isPlaying = 0;
    PearsSoundSetPaused(self, NO);
    PearsSoundSetClock(self, 0.0);
    id<NSSoundDelegate> delegate = _delegate;
    SEL selector = @selector(sound:didFinishPlaying:);
    if (delegate != nil && [delegate respondsToSelector:selector])
        [delegate sound:self didFinishPlaying:NO];
    return 1;
}

- (void)encodeWithCoder:(NSCoder *)coder
{
    [coder encodeObject:_name forKey:@"NSSoundName"];
    [coder encodeObject:_url forKey:@"NSSoundURL"];
    [coder encodeObject:_data forKey:@"NSSoundData"];
    [coder encodeFloat:_volume forKey:@"NSSoundVolume"];
    [coder encodeBool:_flags.shouldLoop forKey:@"NSSoundLoops"];
    [coder encodeObject:_deviceUID forKey:@"NSSoundDeviceUID"];
}

- (instancetype)initWithCoder:(NSCoder *)coder
{
    self = [self init];
    if (self != nil) {
        _name = [[coder decodeObjectOfClass:[NSString class] forKey:@"NSSoundName"] copy];
        _url = [coder decodeObjectOfClass:[NSURL class] forKey:@"NSSoundURL"];
        _data = [coder decodeObjectOfClass:[NSData class] forKey:@"NSSoundData"];
        _volume = [coder decodeFloatForKey:@"NSSoundVolume"];
        if (!isfinite(_volume))
            _volume = 1.0f;
        _volume = fminf(1.0f, fmaxf(0.0f, _volume));
        _flags.shouldLoop = [coder decodeBoolForKey:@"NSSoundLoops"];
        _deviceUID = [[coder decodeObjectOfClass:[NSString class]
                                           forKey:@"NSSoundDeviceUID"] copy];
    }
    return self;
}

- (id)copyWithZone:(NSZone *)zone
{
    NSSound *copy = [[[self class] allocWithZone:zone] init];
    copy->_name = [_name copy];
    copy->_url = [_url copy];
    copy->_data = [_data copy];
    copy->_deviceUID = [_deviceUID copy];
    copy->_channelMapping = [_channelMapping copy];
    copy->_flags.shouldLoop = _flags.shouldLoop;
    copy->_volume = _volume;
    PearsSoundSetClock(copy, PearsSoundClock(self));
    return copy;
}

@end
