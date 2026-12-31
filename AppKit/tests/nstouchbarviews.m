// SPDX-License-Identifier: MIT
// Sanity checks for Touch Bar view defaults and customization ordering.
#import <AppKit/NSTouchBarView.h>
#import <AppKit/NSTouchBarRangeView.h>
#import <AppKit/NSTouchBarCustomizableConfiguration.h>
#import <AppKit/NSTouchBarControlStripGrabber.h>

int main(void) {
    NSTouchBarView *view = [[NSTouchBarView alloc] initWithFrame:NSMakeRect(0, 0, 300, 30)];
    if (view.defaultItemPadding < 0 || view.isMissingEscKeyReplacement) return 1;

    NSTouchBarRangeView *range = [[NSTouchBarRangeView alloc] initWithFrame:NSMakeRect(0, 0, 100, 20)];
    range.handleMask = 3;
    if ([range handleAtPoint:NSMakePoint(1, 10)] != 1 ||
        [range handleAtPoint:NSMakePoint(99, 10)] != 2) return 2;

    NSTouchBarCustomizableConfiguration *configuration =
        [[NSTouchBarCustomizableConfiguration alloc] initWithIdentifier:@"fixture"];
    configuration.defaultItemIdentifiers = @[@"a", @"b"];
    configuration.allowedItemIdentifiers = @[@"b"];
    configuration.requiredItemIdentifiers = @[@"a"];
    NSArray *presented = configuration.presentedItemIdentifiers;
    if (presented.count != 2 || ![presented[0] isEqual:@"a"] ||
        ![presented[1] isEqual:@"b"]) return 3;

    NSTouchBarControlStripGrabber *grabber =
        [[NSTouchBarControlStripGrabber alloc] initWithFrame:NSZeroRect];
    if (!grabber.enabled || grabber.intrinsicContentSize.width <= 0) return 4;
    return 0;
}
