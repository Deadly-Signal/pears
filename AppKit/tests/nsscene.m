// SPDX-License-Identifier: MIT
#import <AppKit/NSScene.h>
#import <AppKit/NSSceneConfiguration.h>
#import <AppKit/NSSceneConnectionOptions.h>
#import <AppKit/NSSceneSession.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSString.h>
#import <assert.h>

int main(void)
{
    NSSceneConfiguration *configuration = [[NSSceneConfiguration alloc] init];
    configuration.sceneClass = [NSScene class];
    assert(configuration.sceneClass == [NSScene class]);
    NSSceneConfiguration *configurationCopy = [configuration copy];
    assert(configurationCopy.sceneClass == [NSScene class]);

    NSSceneSession *session = [[NSSceneSession alloc] initWithPersistentIdentifier:@"scene-test"];
    session.userInfo = @{@"source": @"test"};
    NSSceneConnectionOptions *options = [[NSSceneConnectionOptions alloc] init];
    options.requestParameters = @{@"kind": @"document"};
    NSScene *scene = [[NSScene alloc] initWithSession:session connectionOptions:options];
    scene.title = @"Test scene";
    scene.role = @"window";
    assert(scene.session == session);
    assert([scene.title isEqualToString:@"Test scene"]);
    assert([options.requestParameters count] == 1);
    assert([[NSScene activeScenes] containsObject:scene]);
    [NSScene disconnectScene:scene];
    assert(![[NSScene activeScenes] containsObject:scene]);
    return 0;
}
