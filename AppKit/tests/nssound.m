// SPDX-License-Identifier: MIT
// Focused NSSound value/state fixture; it does not assert device playback.
#import <AppKit/NSSound.h>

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

    SoundFixtureDelegate *delegate = [[SoundFixtureDelegate alloc] init];
    sound.delegate = delegate;
    if (![sound play] || !sound.isPlaying || [sound play])
        return 3;
    if (![sound pause] || [sound pause] || ![sound resume] || [sound resume])
        return 4;
    if (![sound stop] || sound.isPlaying || !delegate.called || delegate.finished)
        return 5;
    if ([sound stop])
        return 6;

    NSSound *named = [NSSound soundNamed:@"fixture"];
    if (named == nil || ![named.name isEqual:@"fixture"])
        return 7;
    return 0;
}
