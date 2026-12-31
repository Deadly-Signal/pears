// SPDX-License-Identifier: MIT
// Verify the NSWindowController nib-loading and lifecycle fallback contract.
#import <AppKit/NSWindowController.h>
#import <AppKit/NSWindow.h>
#import <Foundation/NSArray.h>

@interface NSWindowController (TopLevelObjectsTesting)
@property (nonatomic, retain) NSArray *topLevelObjects;
@end

@interface LoadControllerProbe : NSWindowController {
    unsigned int _willLoadCount;
    unsigned int _didLoadCount;
}
@property (readonly) unsigned int willLoadCount;
@property (readonly) unsigned int didLoadCount;
@end

@implementation LoadControllerProbe
- (unsigned int)willLoadCount { return _willLoadCount; }
- (unsigned int)didLoadCount { return _didLoadCount; }
- (void)windowWillLoad { _willLoadCount++; }
- (void)windowDidLoad { _didLoadCount++; }
@end

int main(void)
{
    LoadControllerProbe *controller =
        [[LoadControllerProbe alloc] initWithWindowNibName:@"MissingWindow"];
    if (controller.isWindowLoaded || controller.windowIfLoaded != nil)
        return 1;

    NSWindow *window = controller.window;
    if (window == nil || !controller.isWindowLoaded ||
        controller.windowIfLoaded != window || controller.willLoadCount != 1 ||
        controller.didLoadCount != 1)
        return 2;

    if (controller.window != window || controller.willLoadCount != 1 ||
        controller.didLoadCount != 1 || controller.topLevelObjects.count == 0)
        return 3;

    if (![controller shouldPerformSegueWithIdentifier:@"unimplemented"
                                                sender:nil])
        return 4;
    if (![[controller windowTitleForDocumentDisplayName:@"Untitled"]
            isEqualToString:@"Untitled"])
        return 5;
    [controller prepareForSegue:nil sender:nil];
    [controller close];
    return 0;
}
