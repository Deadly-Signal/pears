// SPDX-License-Identifier: MIT
// NSSound validates container signatures and exercises backend-independent state.
#import <AppKit/NSSound.h>

@interface NSSoundStateDelegate : NSObject <NSSoundDelegate>
@property BOOL called;
@property BOOL finished;
@end

@implementation NSSoundStateDelegate
- (void)sound:(NSSound *)sound didFinishPlaying:(BOOL)finished
{
    (void)sound;
    _called = YES;
    _finished = finished;
}
@end

int main(void)
{
    const unsigned char waveHeader[] = {
        'R', 'I', 'F', 'F', 0, 0, 0, 0, 'W', 'A', 'V', 'E',
        'f', 'm', 't', ' '
    };
    NSData *validData = [NSData dataWithBytes:waveHeader length:sizeof(waveHeader)];
    NSSound *sound = [[NSSound alloc] initWithData:validData];
    if (sound == nil || sound.duration != 0.0 || sound.volume != 1.0f)
        return 1;
    if ([[NSSound alloc] initWithData:[NSData data]])
        return 2;
    NSSoundStateDelegate *delegate = [[NSSoundStateDelegate alloc] init];
    sound.delegate = delegate;
    if (![sound play] || !sound.isPlaying || [sound play])
        return 3;
    if (![sound pause] || [sound pause] || ![sound resume] || [sound resume])
        return 4;
    sound.loops = 1;
    sound.volume = 0.5f;
    if (![sound stop] || sound.isPlaying || !delegate.called || delegate.finished ||
        !sound.loops || sound.volume != 0.5f)
        return 5;
    NSSound *named = [NSSound soundNamed:@"state-fixture"];
    if (named == nil || [NSSound soundNamed:@"state-fixture"] != named)
        return 6;
    unsigned char ogg[47] = { 0 };
    ogg[0] = 'O'; ogg[1] = 'g'; ogg[2] = 'g'; ogg[3] = 'S';
    ogg[5] = 2;
    ogg[7] = 0x77; ogg[8] = 0x01;
    ogg[26] = 1; ogg[27] = 19;
    ogg[28] = 'O'; ogg[29] = 'p'; ogg[30] = 'u'; ogg[31] = 's';
    ogg[32] = 'H'; ogg[33] = 'e'; ogg[34] = 'a'; ogg[35] = 'd';
    NSSound *opus = [[NSSound alloc] initWithData:
        [NSData dataWithBytes:ogg length:sizeof(ogg)]];
    if (opus == nil || opus.duration < 1.99 || opus.duration > 2.01)
        return 7;
    unsigned char flac[42] = { 'f', 'L', 'a', 'C', 0x80, 0, 0, 34 };
    unsigned long long streamInfo = ((unsigned long long)44100 << 44) | 88200;
    for (unsigned int index = 0; index < 8; ++index)
        flac[17 - index] = (unsigned char)(streamInfo >> (index * 8));
    NSSound *lossless = [[NSSound alloc] initWithData:
        [NSData dataWithBytes:flac length:sizeof(flac)]];
    if (lossless == nil || lossless.duration < 1.99 || lossless.duration > 2.01)
        return 8;
    return 0;
}
