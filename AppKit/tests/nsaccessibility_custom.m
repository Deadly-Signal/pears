// SPDX-License-Identifier: MIT
#import <AppKit/NSAccessibilityCustom.h>

static signed char TestCustomAction(void)
{
    return 1;
}

int main(void)
{
    NSAccessibilityCustomAction *action =
        [[NSAccessibilityCustomAction alloc] initWithName:@"activate"
                                                   handler:^signed char(void) { return TestCustomAction(); }];
    if (![action.name isEqualToString:@"activate"] || ![action accessibilityPerformAction])
        return 1;

    NSAccessibilityCustomRotorSearchParameters *parameters =
        [[NSAccessibilityCustomRotorSearchParameters alloc] init];
    parameters.searchDirection = -1;
    parameters.filterString = @"heading";
    if (parameters.searchDirection != -1 ||
        ![parameters.filterString isEqualToString:@"heading"])
        return 2;

    NSAccessibilityMockUIElement *mock =
        [NSAccessibilityMockUIElement elementWithRole:@"AXButton"
                                               subrole:@"AXDefaultButton"
                                                parent:nil];
    if (![[mock accessibilityAttributeValue:@"AXRole"] isEqual:@"AXButton"] ||
        ![[mock accessibilityAttributeValue:@"AXSubrole"] isEqual:@"AXDefaultButton"] ||
        mock.accessibilityAttributeNames.count == 0)
        return 3;
    NSAccessibilityProxy *proxy = [[NSAccessibilityProxy alloc] initWithRealElement:mock];
    if (![proxy.accessibilityAttributeNames isEqual:mock.accessibilityAttributeNames] ||
        ![[proxy accessibilityAttributeValue:@"AXRole"] isEqual:@"AXButton"])
        return 4;
    if ([NSAccessibilityColorUtilities redValueFromAccessibilityValueString:@"0.25"] != 0.25)
        return 5;
    return 0;
}
