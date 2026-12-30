// SPDX-License-Identifier: MIT
// Exercises the public keyed construction and value accessors.
#import <AppKit/NSDraggingImageComponent.h>

int main(void)
{
    NSString *key = @"preview";
    NSDraggingImageComponent *component = [[NSDraggingImageComponent alloc]
        initWithKey:key];
    id contents = [[NSObject alloc] init];
    NSRect frame = NSMakeRect(2.0, 3.0, 40.0, 20.0);
    component.contents = contents;
    component.frame = frame;
    if (![component.key isEqualToString:@"preview"] ||
        component.image != contents || !NSEqualRects(component.frame, frame) ||
        component.animationKeyFrameBlock != nil)
        return 1;
    return 0;
}
