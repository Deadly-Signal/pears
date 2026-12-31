// SPDX-License-Identifier: MIT
#import <AppKit/NSTextFormattingViewControllerComponent.h>
#import <AppKit/NSTextFormattingViewControllerComponentGroup.h>
#import <AppKit/NSTextFormattingViewControllerConfiguration.h>
#import <AppKit/NSTextFormattingViewControllerFormattingDescriptor.h>
#import <AppKit/NSTextFormattingViewControllerFormattingStyle.h>
#import <AppKit/NSTextPlaceholderAttachment.h>
#import <assert.h>
int main(void) {
    @autoreleasepool {
        _NSTextFormattingViewControllerComponent *component = [[_NSTextFormattingViewControllerComponent alloc] initWithComponentKey:@"font" preferredSize:2];
        assert(component.preferredSize == 2);
        _NSTextFormattingViewControllerComponentGroup *group = [[_NSTextFormattingViewControllerComponentGroup alloc] initWithComponents:@[component]];
        _NSTextFormattingViewControllerConfiguration *configuration = [[_NSTextFormattingViewControllerConfiguration alloc] initWithGroups:@[group]];
        assert(configuration._hasAvailableComponents);
        assert([configuration copy] != nil);
        _NSTextFormattingViewControllerFormattingStyle *style = [[_NSTextFormattingViewControllerFormattingStyle alloc] initWithStyleKey:@"body" title:@"Body" attributes:@{}];
        assert([style.styleKey isEqualToString:@"body"]);
        _NSTextFormattingViewControllerFormattingDescriptor *descriptor = [[_NSTextFormattingViewControllerFormattingDescriptor alloc] init];
        assert(descriptor._lineHeightMultiple == 1.0);
        _NSTextPlaceholderAttachment *attachment = [[_NSTextPlaceholderAttachment alloc] init];
        attachment.attachmentRange = NSMakeRange(3, 1);
        assert(attachment.attachmentRange.location == 3);
    }
    return 0;
}
