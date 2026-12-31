// SPDX-License-Identifier: MIT
#import <AppKit/NSHelpAttachment.h>

int main(void)
{
    NSHelpAttachment *attachment =
        [[NSHelpAttachment alloc] initWithFileName:@"guide.html"
                                        markerName:@"intro"];
    if (![[attachment fileName] isEqualToString:@"guide.html"] ||
        ![[attachment markerName] isEqualToString:@"intro"])
        return 1;
    return 0;
}
