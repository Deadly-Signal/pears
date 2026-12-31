// SPDX-License-Identifier: MIT
#import <AppKit/NSStoryboard.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSError.h>
#import <Foundation/NSString.h>

@interface StoryboardSegueSource : NSObject
@property BOOL prepared;
@end
@implementation StoryboardSegueSource
- (void)prepareForSegue:(NSStoryboardSegue *)segue sender:(id)sender
{
    (void)segue;
    (void)sender;
    self.prepared = YES;
}
@end

int main(void)
{
    StoryboardSegueSource *source = [[StoryboardSegueSource alloc] init];
    NSObject *destination = [[NSObject alloc] init];
    __block BOOL performed = NO;
    NSStoryboardSegue *segue = [NSStoryboardSegue segueWithIdentifier:@"to-destination"
        source:source destination:destination performHandler:^{ performed = YES; }];
    if (![segue.identifier isEqualToString:@"to-destination"] ||
        segue.sourceController != source || segue.destinationController != destination)
        return 1;
    [segue perform];
    if (!source.prepared || !performed)
        return 2;
    NSStoryboardScene *scene = [[NSStoryboardScene alloc] init];
    scene.sceneController = destination;
    if (scene.sceneController != destination)
        return 3;
    return 0;
}
