// SPDX-License-Identifier: MIT
// Focused NSSound value/state fixture; it does not assert device playback.
#import <AppKit/NSSound.h>
#include <math.h>

@interface SoundFixtureDelegate : NSObject <NSSoundDelegate>
@property BOOL called;
@property BOOL finished;
@end

@implementation SoundFixtureDelegate
- (void)sound:(NSSound *)sound didFinishPlaying:(BOOL)finished
{
    (void)sound;
    self.called = YES;
    self.finished = finished;
}
@end

int main(void)
{
    NSSound *sound = [[NSSound alloc] initWithData:[NSData data]];
    if (sound == nil || sound.volume != 1.0f)
        return 1;
    sound.volume = 2.0f;
    sound.currentTime = 7.5;
    sound.loops = 1;
    sound.playbackDeviceIdentifier = @"fixture-device";
    if (sound.volume != 1.0f || sound.currentTime != 7.5 ||
        !sound.loops || ![sound.playbackDeviceIdentifier isEqual:@"fixture-device"])
        return 2;
    sound.volume = 0.25f;
    if (sound.volume != 0.25f)
        return 3;
    sound.volume = -0.5f;
    if (sound.volume != 0.0f)
        return 4;
    sound.volume = NAN;
    if (sound.volume != 0.0f)
        return 5;
    sound.volume = 1.0f;

    SoundFixtureDelegate *delegate = [[SoundFixtureDelegate alloc] init];
    sound.delegate = delegate;
    if (![sound play] || !sound.isPlaying || [sound play])
        return 6;
    if (![sound pause] || [sound pause] || ![sound resume] || [sound resume])
        return 7;
    if (![sound stop] || sound.isPlaying || !delegate.called || delegate.finished)
        return 8;
    if ([sound stop])
        return 9;

    NSSound *named = [NSSound soundNamed:@"fixture"];
    if (named == nil || ![named.name isEqual:@"fixture"])
        return 10;
    return 0;
}
