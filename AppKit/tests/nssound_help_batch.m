// SPDX-License-Identifier: MIT
// Covers sound completion transitions and registered local Help Book dispatch.
#import <AppKit/NSSound.h>
#import <AppKit/NSHelpManager.h>
#import <Foundation/NSBundle.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSURL.h>

@interface NSSoundHelpBatchDelegate : NSObject <NSSoundDelegate> {
@public
    BOOL finished;
    NSUInteger callbackCount;
}
@end

@implementation NSSoundHelpBatchDelegate
- (void)sound:(NSSound *)sound didFinishPlaying:(BOOL)didFinish
{
    (void)sound;
    finished = didFinish;
    callbackCount++;
}
@end

@interface NSSoundHelpBatchBundle : NSBundle {
    NSDictionary *_info;
    NSURL *_url;
}
- (instancetype)initWithInfo:(NSDictionary *)info URL:(NSURL *)url;
@end

@implementation NSSoundHelpBatchBundle
- (instancetype)initWithInfo:(NSDictionary *)info URL:(NSURL *)url
{
    self = [super init];
    if (self != nil) {
        _info = [info copy];
        _url = [url copy];
    }
    return self;
}
- (NSDictionary *)infoDictionary { return _info; }
- (NSURL *)bundleURL { return _url; }
@end

int main(void)
{
    const unsigned char waveHeader[] = {
        'R', 'I', 'F', 'F', 0, 0, 0, 0, 'W', 'A', 'V', 'E',
        'f', 'm', 't', ' '
    };
    NSSound *sound = [[NSSound alloc] initWithData:
        [NSData dataWithBytes:waveHeader length:sizeof(waveHeader)]];
    NSSoundHelpBatchDelegate *delegate = [[NSSoundHelpBatchDelegate alloc] init];
    sound.delegate = delegate;
    if (sound == nil || ![sound play])
        return 1;
    [sound soundEngineDidFinishPlaying:nil];
    if (sound.isPlaying || !delegate->finished || delegate->callbackCount != 1)
        return 2;

    NSHelpManager *manager = [NSHelpManager sharedHelpManager];
    NSSoundHelpBatchBundle *bundle = [[NSSoundHelpBatchBundle alloc]
        initWithInfo:@{@"CFBundleHelpBookName": @"BatchBook",
                       @"CFBundleHelpBookFolder": @"Resources/Help"}
        URL:[NSURL fileURLWithPath:@"/Applications/Batch.app"]];
    if (![manager registerBooksInBundle:bundle])
        return 3;
    NSObject *object = [[NSObject alloc] init];
    [manager setHelpAnchor:@"topic" inBook:@"BatchBook" forObject:object];
    if ([manager _helpBundleForObject:object] != bundle ||
        ![[manager helpAnchorForObject:object] isEqualToString:@"topic"])
        return 4;
    [manager _cleanupHelpForQuit];
    return 0;
}
