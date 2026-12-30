// SPDX-License-Identifier: MIT
// Covers parsed WAV duration/time bounds and Help search request validation.
#import <AppKit/NSSound.h>
#import <AppKit/NSHelpManager.h>

int main(void)
{
    const unsigned char wave[] = {
        'R','I','F','F', 40,0,0,0, 'W','A','V','E',
        'f','m','t',' ', 16,0,0,0, 1,0, 1,0,
        0x10,0x27,0,0, 0x20,0x4e,0,0, 2,0, 16,0,
        'd','a','t','a', 4,0,0,0, 0,0,0,0
    };
    NSSound *sound = [[NSSound alloc] initWithData:
        [NSData dataWithBytes:wave length:sizeof(wave)]];
    if (sound == nil || sound.duration != 0.0001)
        return 1;
    sound.currentTime = 0.00005;
    if (sound.currentTime != 0.00005)
        return 2;
    sound.currentTime = 1.0;
    if (sound.currentTime != 0.00005)
        return 3;
    [[NSHelpManager sharedHelpManager] findString:@"" inBook:nil];
    [[NSHelpManager sharedHelpManager] findString:@"installation" inBook:@"BatchBook"];
    return 0;
}
