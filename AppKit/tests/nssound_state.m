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
    return 0;
}
