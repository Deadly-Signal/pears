// SPDX-License-Identifier: MIT
// Exercises keyed construction, copied identifiers, and retained contents.
#import <AppKit/NSDraggingImageComponent.h>

int main(void)
{
    NSMutableString *mutableKey = [NSMutableString stringWithString:@"preview"];
    NSDraggingImageComponent *component = [[NSDraggingImageComponent alloc]
        initWithKey:mutableKey];
    [mutableKey appendString:@"-mutated"];
    if (![component.key isEqualToString:@"preview"])
        return 1;

    NSMutableString *replacementKey =
        [NSMutableString stringWithString:@"replacement"];
    component.key = replacementKey;
    [replacementKey appendString:@"-mutated"];
    if (![component.key isEqualToString:@"replacement"])
        return 2;

    id contents = [[NSObject alloc] init];
    NSRect frame = NSMakeRect(2.0, 3.0, 40.0, 20.0);
    component.contents = contents;
    component.frame = frame;
    if (component.contents != contents || component.image != contents ||
        !NSEqualRects(component.frame, frame) ||
        component.animationKeyFrameBlock != nil)
        return 3;

    NSMutableString *mutableContentsKey =
        [NSMutableString stringWithString:@"content-key"];
    component.key = mutableContentsKey;
    [mutableContentsKey appendString:@"-changed"];
    if (![component.key isEqualToString:@"content-key"])
        return 7;

    NSObject *replacementContents = [[NSObject alloc] init];
    component.contents = replacementContents;
    if (component.contents != replacementContents ||
        component.image != replacementContents)
        return 8;

    component.key = @"preview";
    NSString *description = component.description;
    if ([description rangeOfString:@"preview"].location == NSNotFound ||
        [description rangeOfString:NSStringFromRect(frame)].location ==
            NSNotFound)
        return 4;

    component.contents = nil;
    component.frame = NSZeroRect;
    if (component.contents != nil || component.image != nil ||
        !NSEqualRects(component.frame, NSZeroRect))
        return 5;

    NSDraggingImageComponent *factoryComponent =
        [NSDraggingImageComponent draggingImageComponentWithKey:@"factory"];
    if (factoryComponent == nil ||
        ![factoryComponent.key isEqualToString:@"factory"])
        return 6;
    return 0;
}
