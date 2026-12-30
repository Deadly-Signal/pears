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

    NSDraggingImageComponent *factoryComponent =
        [NSDraggingImageComponent draggingImageComponentWithKey:@"factory"];
    if (factoryComponent == nil ||
        ![factoryComponent.key isEqualToString:@"factory"])
        return 4;
    return 0;
}
