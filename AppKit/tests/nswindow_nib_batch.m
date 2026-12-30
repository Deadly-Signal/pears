// SPDX-License-Identifier: MIT
// Exercise nib top-level window resolution and controller lifecycle ordering.
#import <AppKit/NSWindow.h>
#import <AppKit/NSWindowController.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSString.h>

@interface NSWindowController (TopLevelObjectsFixture)
@property (readonly) NSArray *topLevelObjects;
@end

@interface NSNib : NSObject
- (instancetype)initWithNibNamed:(NSString *)name bundle:(id)bundle;
- (BOOL)instantiateWithOwner:(id)owner topLevelObjects:(NSArray **)objects;
@end

@implementation NSNib
- (instancetype)initWithNibNamed:(NSString *)name bundle:(id)bundle
{
    (void)bundle;
    return name.length != 0 ? [super init] : nil;
}
- (BOOL)instantiateWithOwner:(id)owner topLevelObjects:(NSArray **)objects
{
    (void)owner;
    NSWindow *window = [[NSWindow alloc] init];
    if (window == nil)
        return NO;
    *objects = @[window, [[NSObject alloc] init]];
    return YES;
}
@end

@interface NibLifecycleProbe : NSWindowController {
    unsigned int _willCount;
    unsigned int _didCount;
}
@property (readonly) unsigned int willCount;
@property (readonly) unsigned int didCount;
@end

@implementation NibLifecycleProbe
- (unsigned int)willCount { return _willCount; }
- (unsigned int)didCount { return _didCount; }
- (NSArray *)topLevelObjects { return [super topLevelObjects]; }
- (void)windowWillLoad { _willCount++; }
- (void)windowDidLoad { _didCount++; }
@end

int main(void)
{
    NibLifecycleProbe *controller =
        [[NibLifecycleProbe alloc] initWithWindowNibName:@"Window"];
    NSWindow *window = controller.window;
    if (window == nil || controller.windowIfLoaded != window ||
        controller.topLevelObjects.count != 2 || controller.willCount != 1 ||
        controller.didCount != 1)
        return 1;
    if (controller.window != window || controller.willCount != 1 ||
        controller.didCount != 1)
        return 2;
    return 0;
}
