// SPDX-License-Identifier: MIT
#import <AppKit/NSSound.h>
#import <Foundation/NSFileManager.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSCoder.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSBundle.h>
#import <Foundation/NSPathUtilities.h>
#import <objc/runtime.h>
#include <math.h>
#include <limits.h>
#include <string.h>
#include <dlfcn.h>

static char PearsSoundClockKey;
static char PearsSoundPausedKey;
static char PearsSoundDurationKey;
static char PearsSoundRegistryKey;
static char PearsSoundStateKey;
typedef signed char (*PearsSoundPlayFunction)(id, SEL);
typedef void (*PearsSoundControlFunction)(id, SEL);
typedef void (*PearsSoundVolumeFunction)(id, SEL, float);

static PearsSoundPlayFunction PearsSoundBackendPlay(void)
{
    static PearsSoundPlayFunction function;
    static BOOL lookedUp;
    @synchronized([NSSound class]) {
        if (!lookedUp) {
            lookedUp = YES;
            function = (PearsSoundPlayFunction)dlsym(RTLD_DEFAULT,
                                                       "PearsSoundBackendPlay");
        }
    }
    return function;
}

static void *PearsSoundBackendSymbol(const char *name)
{
    return dlsym(RTLD_DEFAULT, name);
}

static void PearsSoundBackendControl(NSSound *sound, SEL selector,
                                     const char *name)
{
    PearsSoundControlFunction function =
        (PearsSoundControlFunction)PearsSoundBackendSymbol(name);
    if (function != NULL)
        function(sound, selector);
}

static NSMutableDictionary *PearsSoundRegistry(void)
{
    static NSMutableDictionary *registry;
    @synchronized([NSSound class]) {
        if (registry != nil)
            return registry;
        registry = [[NSMutableDictionary alloc] init];
    }
    return registry;
}

static BOOL PearsSoundValidData(NSData *data)
{
    if (data.length < 12)
        return NO;
    const unsigned char *bytes = data.bytes;
    if (data.length >= 12 &&
        ((memcmp(bytes, "RIFF", 4) == 0 && memcmp(bytes + 8, "WAVE", 4) == 0) ||
         (memcmp(bytes, "FORM", 4) == 0 &&
          (memcmp(bytes + 8, "AIFF", 4) == 0 || memcmp(bytes + 8, "AIFC", 4) == 0)) ||
         (memcmp(bytes, "caff", 4) == 0))
       ) {
        if (data.length < 16)
            return NO;
        return YES;
    }
    if (data.length >= 4 && memcmp(bytes, "OggS", 4) == 0)
        return YES;
    if (data.length >= 42 && memcmp(bytes, "fLaC", 4) == 0)
        return YES;
    if (data.length >= 3 && memcmp(bytes, "ID3", 3) == 0)
        return YES;
    if (data.length >= 2 && bytes[0] == 0xff && (bytes[1] & 0xe0) == 0xe0)
        return YES;
    return NO;
}

static unsigned int PearsSoundBE32(const unsigned char *bytes)
{
    return ((unsigned int)bytes[0] << 24) |
           ((unsigned int)bytes[1] << 16) |
           ((unsigned int)bytes[2] << 8) | (unsigned int)bytes[3];
}

static unsigned long long PearsSoundBE64(const unsigned char *bytes)
{
    return ((unsigned long long)PearsSoundBE32(bytes) << 32) |
           PearsSoundBE32(bytes + 4);
}

static double PearsSoundExtended80(const unsigned char *bytes)
{
    unsigned int exponent = ((unsigned int)(bytes[0] & 0x7f) << 8) | bytes[1];
    unsigned long long mantissa = PearsSoundBE64(bytes + 2);
    if (exponent == 0 || exponent == 0x7fff || mantissa == 0)
        return 0.0;
    double value = ldexp((double)mantissa, (int)exponent - 16383 - 63);
    return (bytes[0] & 0x80) ? -value : value;
}

static double PearsSoundAIFFDuration(NSData *data)
{
    const unsigned char *bytes = data.bytes;
    NSUInteger length = data.length;
    if (length < 12 || memcmp(bytes, "FORM", 4) != 0)
        return 0.0;
    unsigned long long frames = 0;
    double rate = 0.0;
    for (NSUInteger offset = 12; offset + 8 <= length;) {
        unsigned int size = PearsSoundBE32(bytes + offset + 4);
        NSUInteger payload = offset + 8;
        if ((NSUInteger)size > length - payload)
            break;
        if (memcmp(bytes + offset, "COMM", 4) == 0 && size >= 18) {
            frames = PearsSoundBE32(bytes + payload + 2);
            rate = PearsSoundExtended80(bytes + payload + 8);
        }
        NSUInteger next = payload + (NSUInteger)size + (size & 1u);
        if (next <= offset || next > length)
            break;
        offset = next;
    }
    return rate > 0.0 && isfinite(rate) ? (double)frames / rate : 0.0;
}

static double PearsSoundCAFDuration(NSData *data)
{
    const unsigned char *bytes = data.bytes;
    NSUInteger length = data.length;
    if (length < 8 || memcmp(bytes, "caff", 4) != 0)
        return 0.0;
    double rate = 0.0;
    unsigned long long dataBytes = 0;
    unsigned int bytesPerPacket = 0;
    unsigned int framesPerPacket = 0;
    for (NSUInteger offset = 8; offset + 12 <= length;) {
        unsigned long long chunkSize = PearsSoundBE64(bytes + offset + 4);
        NSUInteger payload = offset + 12;
        if (chunkSize == ULLONG_MAX &&
            memcmp(bytes + offset, "data", 4) == 0)
            chunkSize = (unsigned long long)(length - payload);
        if (chunkSize > (unsigned long long)(length - payload))
            break;
        if (memcmp(bytes + offset, "desc", 4) == 0 && chunkSize >= 32) {
            unsigned long long bits = PearsSoundBE64(bytes + payload);
            memcpy(&rate, &bits, sizeof(rate));
            bytesPerPacket = PearsSoundBE32(bytes + payload + 16);
            framesPerPacket = PearsSoundBE32(bytes + payload + 20);
        } else if (memcmp(bytes + offset, "data", 4) == 0 && chunkSize >= 4) {
            dataBytes = chunkSize - 4;
        }
        if (chunkSize > (unsigned long long)(NSUInteger)-1 - payload)
            break;
        NSUInteger next = payload + (NSUInteger)chunkSize;
        if (next <= offset || next > length)
            break;
        offset = next;
    }
    if (rate <= 0.0 || !isfinite(rate) || bytesPerPacket == 0 ||
        framesPerPacket == 0)
        return 0.0;
    return ((double)dataBytes / bytesPerPacket * framesPerPacket) / rate;
}

static double PearsSoundFLACDuration(NSData *data)
{
    const unsigned char *bytes = data.bytes;
    NSUInteger length = data.length;
    if (length < 8 || memcmp(bytes, "fLaC", 4) != 0)
        return 0.0;
    NSUInteger offset = 4;
    while (offset <= length && length - offset >= 4) {
        unsigned char type = bytes[offset] & 0x7f;
        NSUInteger size = ((NSUInteger)bytes[offset + 1] << 16) |
            ((NSUInteger)bytes[offset + 2] << 8) | bytes[offset + 3];
        offset += 4;
        if (size > length - offset)
            return 0.0;
        if (type == 0) {
            if (size != 34)
                return 0.0;
            unsigned long long packed = PearsSoundBE64(bytes + offset + 10);
            unsigned int rate = (unsigned int)((packed >> 44) & 0xfffff);
            unsigned long long samples = packed & UINT64_C(0xfffffffff);
            return rate == 0 ? 0.0 : (double)samples / rate;
        }
        if (bytes[offset - 4] & 0x80)
            break;
        offset += size;
    }
    return 0.0;
}

static double PearsSoundMP3Duration(NSData *data)
{
    const unsigned char *bytes = data.bytes;
    NSUInteger length = data.length;
    NSUInteger offset = 0;
    if (length >= 10 && memcmp(bytes, "ID3", 3) == 0) {
        if ((bytes[6] | bytes[7] | bytes[8] | bytes[9]) & 0x80)
            return 0.0;
        offset = 10 + (((NSUInteger)bytes[6] & 0x7f) << 21) +
            (((NSUInteger)bytes[7] & 0x7f) << 14) +
            (((NSUInteger)bytes[8] & 0x7f) << 7) +
            ((NSUInteger)bytes[9] & 0x7f);
        if (bytes[5] & 0x10) {
            if (offset > length || length - offset < 10)
                return 0.0;
            offset += 10;
        }
        if (offset > length)
            return 0.0;
    }
    unsigned long long samples = 0;
    double firstRate = 0.0;
    for (; offset + 4 <= length; ++offset) {
        unsigned int header = ((unsigned int)bytes[offset] << 24) |
            ((unsigned int)bytes[offset + 1] << 16) |
            ((unsigned int)bytes[offset + 2] << 8) | bytes[offset + 3];
        if ((header & UINT32_C(0xffe00000)) != UINT32_C(0xffe00000))
            continue;
        unsigned int version = (header >> 19) & 3u;
        unsigned int layer = (header >> 17) & 3u;
        unsigned int rateIndex = (header >> 10) & 3u;
        unsigned int bitrateIndex = (header >> 12) & 15u;
        if (version == 1 || layer == 0 || rateIndex == 3 ||
            bitrateIndex == 0 || bitrateIndex == 15)
            continue;
        static const unsigned int rates[3] = { 44100, 48000, 32000 };
        double rate = rates[rateIndex];
        if (version == 2)
            rate /= 2.0;
        else if (version == 0)
            rate /= 4.0;
        if (firstRate == 0.0)
            firstRate = rate;
        unsigned int frameSamples = layer == 3 ? 384u :
            (layer == 2 || version == 3 ? 1152u : 576u);
        samples += frameSamples;
        offset += 3;
    }
    return firstRate > 0.0 ? (double)samples / firstRate : 0.0;
}

static unsigned long long PearsSoundLE64(const unsigned char *bytes)
{
    unsigned long long value = 0;
    for (unsigned int index = 0; index < 8; ++index)
        value |= (unsigned long long)bytes[index] << (index * 8);
    return value;
}

static double PearsSoundOggDuration(NSData *data)
{
    const unsigned char *bytes = data.bytes;
    NSUInteger length = data.length;
    double sampleRate = 0.0;
    unsigned long long lastGranule = 0;
    unsigned int preSkip = 0;
    BOOL haveGranule = NO;
    for (NSUInteger offset = 0; offset + 27 <= length;) {
        if (memcmp(bytes + offset, "OggS", 4) != 0 || bytes[offset + 4] != 0)
            break;
        NSUInteger segmentCount = bytes[offset + 26];
        if (segmentCount > length - offset - 27)
            break;
        NSUInteger table = offset + 27;
        NSUInteger payload = table + segmentCount;
        NSUInteger payloadSize = 0;
        for (NSUInteger index = 0; index < segmentCount; ++index)
            payloadSize += bytes[table + index];
        if (payloadSize > length - payload)
            break;
        unsigned long long granule = PearsSoundLE64(bytes + offset + 6);
        if (granule != ULLONG_MAX) {
            lastGranule = granule;
            haveGranule = YES;
        }
        if (sampleRate == 0.0 && payloadSize >= 16) {
            for (NSUInteger index = payload; index + 16 <= payload + payloadSize; ++index) {
                if (memcmp(bytes + index, "OpusHead", 8) == 0) {
                    sampleRate = 48000.0;
                    preSkip = (unsigned int)bytes[index + 10] |
                        ((unsigned int)bytes[index + 11] << 8);
                    break;
                }
                if (bytes[index] == 1 &&
                    memcmp(bytes + index + 1, "vorbis", 6) == 0) {
                    unsigned int rate = (unsigned int)bytes[index + 12] |
                        ((unsigned int)bytes[index + 13] << 8) |
                        ((unsigned int)bytes[index + 14] << 16) |
                        ((unsigned int)bytes[index + 15] << 24);
                    if (rate != 0)
                        sampleRate = rate;
                    break;
                }
            }
        }
        offset = payload + payloadSize;
    }
    if (!haveGranule || sampleRate <= 0.0)
        return 0.0;
    if (lastGranule < preSkip)
        return 0.0;
    return (double)(lastGranule - preSkip) / sampleRate;
}

static double PearsSoundWaveDuration(NSData *data)
{
    const unsigned char *bytes = data.bytes;
    NSUInteger length = data.length;
    if (length < 12 || memcmp(bytes, "RIFF", 4) != 0 ||
        memcmp(bytes + 8, "WAVE", 4) != 0)
        return 0.0;
    unsigned int byteRate = 0;
    unsigned long long dataSize = 0;
    unsigned long long declaredSize =
        (unsigned long long)bytes[4] | ((unsigned long long)bytes[5] << 8) |
        ((unsigned long long)bytes[6] << 16) | ((unsigned long long)bytes[7] << 24);
    if (declaredSize >= 4 && declaredSize + 8 < length)
        length = (NSUInteger)(declaredSize + 8);
    for (NSUInteger offset = 12; offset + 8 <= length;) {
        unsigned int chunkSize = (unsigned int)bytes[offset + 4] |
            ((unsigned int)bytes[offset + 5] << 8) |
            ((unsigned int)bytes[offset + 6] << 16) |
            ((unsigned int)bytes[offset + 7] << 24);
        NSUInteger payload = offset + 8;
        if (chunkSize > length - payload)
            break;
        if (memcmp(bytes + offset, "fmt ", 4) == 0 && chunkSize >= 12) {
            byteRate = (unsigned int)bytes[payload + 8] |
                ((unsigned int)bytes[payload + 9] << 8) |
                ((unsigned int)bytes[payload + 10] << 16) |
                ((unsigned int)bytes[payload + 11] << 24);
        } else if (memcmp(bytes + offset, "data", 4) == 0) {
            dataSize += chunkSize;
        }
        NSUInteger next = payload + chunkSize + (chunkSize & 1u);
        if (next <= offset || next > length)
            break;
        offset = next;
    }
    return byteRate == 0 ? 0.0 : (double)dataSize / (double)byteRate;
}

static double PearsSoundDuration(NSData *data)
{
    if (data == nil || data.length < 4)
        return 0.0;
    const unsigned char *bytes = data.bytes;
    if (data.length >= 12 && memcmp(bytes, "RIFF", 4) == 0)
        return PearsSoundWaveDuration(data);
    if (data.length >= 12 && memcmp(bytes, "FORM", 4) == 0)
        return PearsSoundAIFFDuration(data);
    if (data.length >= 4 && memcmp(bytes, "caff", 4) == 0)
        return PearsSoundCAFDuration(data);
    if ((data.length >= 3 && memcmp(bytes, "ID3", 3) == 0) ||
        (data.length >= 2 && bytes[0] == 0xff && (bytes[1] & 0xe0) == 0xe0))
        return PearsSoundMP3Duration(data);
    if (data.length >= 4 && memcmp(bytes, "fLaC", 4) == 0)
        return PearsSoundFLACDuration(data);
    if (data.length >= 4 && memcmp(bytes, "OggS", 4) == 0)
        return PearsSoundOggDuration(data);
    return 0.0;
}

static NSData *PearsSoundDataAtURL(NSURL *url)
{
    if (url == nil || !url.isFileURL)
        return nil;
    return [NSData dataWithContentsOfURL:url];
}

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
    @synchronized(PearsSoundRegistry()) {
        NSSound *registered = PearsSoundRegistry()[name];
        if (registered != nil)
            return registered;
        NSSound *sound = nil;
        NSArray *directories = @[
            [@"/System/Library/Sounds" stringByStandardizingPath],
            [[NSBundle mainBundle].resourcePath
                stringByAppendingPathComponent:@"Sounds"]
        ];
        NSString *leaf = name.lastPathComponent;
        if ([leaf isEqualToString:@"."] || [leaf isEqualToString:@".."] ||
            [name rangeOfString:@"/"].location != NSNotFound ||
            [name rangeOfString:@"\\"].location != NSNotFound)
            return nil;
        NSArray *extensions = [name.pathExtension length] == 0
            ? @[@"aiff", @"aif", @"wav", @"caf", @"mp3", @"m4a"]
            : @[@""];
        for (NSString *directory in directories) {
            if (directory.length == 0)
                continue;
            for (NSString *extension in extensions) {
                NSString *fileName = extension.length == 0
                    ? name : [name stringByAppendingPathExtension:extension];
                NSURL *url = [NSURL fileURLWithPath:
                    [directory stringByAppendingPathComponent:fileName]];
                NSData *data = PearsSoundDataAtURL(url);
                if (PearsSoundValidData(data)) {
                    sound = [[self alloc] initWithData:data];
                    sound->_url = url;
                    break;
                }
            }
            if (sound != nil)
                break;
        }
        if (sound == nil)
            sound = [[self alloc] init];
        sound->_name = [name copy];
        sound->_flags.skipRegisterSoundName = 1;
        PearsSoundRegistry()[name] = sound;
        objc_setAssociatedObject(sound, &PearsSoundRegistryKey, @YES,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        return sound;
    }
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
    NSData *data = PearsSoundDataAtURL(url);
    if (!PearsSoundValidData(data))
        return nil;
    self = byReference ? [self init] : [self initWithData:data];
    if (self != nil) {
        _url = [url copy];
        _name = [url.lastPathComponent copy];
        if (byReference)
            _data = nil;
    }
    return self;
}

- (instancetype)initWithData:(NSData *)data
{
    if (!PearsSoundValidData(data))
        return nil;
    self = [self init];
    if (self != nil) {
        _data = [data copy];
         objc_setAssociatedObject(self, &PearsSoundDurationKey,
                                  @(PearsSoundDuration(data)),
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(self, &PearsSoundStateKey, @"loaded",
                                 OBJC_ASSOCIATION_COPY_NONATOMIC);
    }
    return self;
}

- (NSString *)name { return _name; }
- (id<NSSoundDelegate>)delegate { return _delegate; }
- (void)setDelegate:(id<NSSoundDelegate>)delegate { _delegate = delegate; }
- (signed char)isPlaying { return (signed char)(_flags.isPlaying != 0); }
- (double)duration
{
    NSNumber *cached = objc_getAssociatedObject(self, &PearsSoundDurationKey);
    if (cached != nil)
        return cached.doubleValue;
    NSData *data = _data ?: PearsSoundDataAtURL(_url);
    double value = PearsSoundDuration(data);
    if (data != nil)
        objc_setAssociatedObject(self, &PearsSoundDurationKey, @(value),
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return value;
}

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
    PearsSoundVolumeFunction function =
        (PearsSoundVolumeFunction)PearsSoundBackendSymbol("PearsSoundBackendSetVolume");
    if (function != NULL)
        function(self, @selector(setVolume:), _volume);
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
    double duration = self.duration;
    if (isfinite(time) && time >= 0.0 &&
        (duration <= 0.0 || time <= duration))
        PearsSoundSetClock(self, time);
}

- (signed char)play
{
    if (_flags.isPlaying)
        return 0;
    if (_data == nil && _url != nil) {
        NSData *loaded = PearsSoundDataAtURL(_url);
        if (!PearsSoundValidData(loaded))
            return 0;
        _data = [loaded copy];
        objc_setAssociatedObject(self, &PearsSoundDurationKey,
                                 @(PearsSoundDuration(loaded)),
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (_data == nil && _url == nil && _name == nil)
        return 0;
    PearsSoundPlayFunction backendPlay = PearsSoundBackendPlay();
    if (backendPlay != NULL && backendPlay(self, @selector(play)) == 0)
        return 0;
    _flags.isPlaying = 1;
    PearsSoundVolumeFunction setVolume =
        (PearsSoundVolumeFunction)PearsSoundBackendSymbol("PearsSoundBackendSetVolume");
    if (setVolume != NULL)
        setVolume(self, @selector(setVolume:), _volume);
    PearsSoundSetPaused(self, NO);
    objc_setAssociatedObject(self, &PearsSoundStateKey, @"playing",
                             OBJC_ASSOCIATION_COPY_NONATOMIC);
    return 1;
}

- (signed char)pause
{
    if (!_flags.isPlaying || PearsSoundPaused(self))
        return 0;
    PearsSoundBackendControl(self, @selector(pause), "PearsSoundBackendPause");
    PearsSoundSetPaused(self, YES);
    objc_setAssociatedObject(self, &PearsSoundStateKey, @"paused",
                             OBJC_ASSOCIATION_COPY_NONATOMIC);
    return 1;
}

- (signed char)resume
{
    if (!_flags.isPlaying || !PearsSoundPaused(self))
        return 0;
    PearsSoundBackendControl(self, @selector(resume), "PearsSoundBackendResume");
    PearsSoundSetPaused(self, NO);
    objc_setAssociatedObject(self, &PearsSoundStateKey, @"playing",
                             OBJC_ASSOCIATION_COPY_NONATOMIC);
    return 1;
}

- (signed char)stop
{
    if (!_flags.isPlaying)
        return 0;
    PearsSoundBackendControl(self, @selector(stop), "PearsSoundBackendStop");
    _flags.isPlaying = 0;
    PearsSoundSetPaused(self, NO);
    PearsSoundSetClock(self, 0.0);
    objc_setAssociatedObject(self, &PearsSoundStateKey, @"stopped",
                             OBJC_ASSOCIATION_COPY_NONATOMIC);
    id<NSSoundDelegate> delegate = _delegate;
    SEL selector = @selector(sound:didFinishPlaying:);
    if (delegate != nil && [delegate respondsToSelector:selector])
        [delegate sound:self didFinishPlaying:NO];
    return 1;
}

- (void)soundEngineDidFinishPlaying:(id)engine
{
    (void)engine;
    if (!_flags.isPlaying)
        return;
    if (_flags.shouldLoop) {
        PearsSoundSetClock(self, 0.0);
        return;
    }
    _flags.isPlaying = 0;
    PearsSoundSetPaused(self, NO);
    objc_setAssociatedObject(self, &PearsSoundStateKey, @"finished",
                             OBJC_ASSOCIATION_COPY_NONATOMIC);
    id<NSSoundDelegate> delegate = _delegate;
    SEL selector = @selector(sound:didFinishPlaying:);
    if (delegate != nil && [delegate respondsToSelector:selector])
        [delegate sound:self didFinishPlaying:YES];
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
        NSData *decodedData = [coder decodeObjectOfClass:[NSData class] forKey:@"NSSoundData"];
        _data = PearsSoundValidData(decodedData) ? [decodedData copy] : nil;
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
    PearsSoundSetPaused(copy, NO);
    return copy;
}

@end
