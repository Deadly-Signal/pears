// SPDX-License-Identifier: MIT
#import <AppKit/NSColorList.h>
#import <AppKit/NSColorPanel.h>
#import <AppKit/NSColorWell.h>
#import <AppKit/NSPasteboard.h>
#import <Foundation/NSFileManager.h>
#import <Foundation/NSString.h>

@interface PearsPickerBatchPasteboard : NSPasteboard
@property (nonatomic, copy) NSString *type;
@property (nonatomic, strong) id value;
- (NSString *)availableTypeFromArray:(NSArray *)types;
- (id)propertyListForType:(NSString *)type;
@end
@implementation PearsPickerBatchPasteboard
- (NSString *)availableTypeFromArray:(NSArray *)types
{
    return [types containsObject:self.type] ? self.type : nil;
}
- (id)propertyListForType:(NSString *)type
{
    return [type isEqualToString:self.type] ? self.value : nil;
}
@end

@interface PearsPickerBatchDrag : NSObject
@property (nonatomic, strong) NSPasteboard *draggingPasteboard;
@property (nonatomic) unsigned long long draggingSourceOperationMask;
@end
@implementation PearsPickerBatchDrag
@end

int main(void)
{
    NSColorPanel *panel = [NSColorPanel sharedColorPanel];
    [NSColorPanel setPickerMask:1UL << NSColorPanelModeGray];
    panel.mode = NSColorPanelModeGray;
    if (panel.mode != NSColorPanelModeGray)
        return 1;
    [NSColorPanel setPickerMask:1UL << NSColorPanelModeRGB];
    if (panel.mode != NSColorPanelModeRGB)
        return 2;

    NSColorList *list = [[NSColorList alloc] initWithName:@"Picker batch"];
    [list insertColor:[NSColor colorWithCalibratedRed:0.2 green:0.4 blue:0.6 alpha:1]
                  key:@"Ocean" atIndex:0];
    [panel attachColorList:list];
    [panel detachColorList:list];

    NSColorWell *well = [[NSColorWell alloc] initWithFrame:NSMakeRect(0, 0, 20, 20)];
    PearsPickerBatchPasteboard *pasteboard =
        [[PearsPickerBatchPasteboard alloc] init];
    PearsPickerBatchDrag *drag = [[PearsPickerBatchDrag alloc] init];
    NSColor *color = [NSColor colorWithCalibratedRed:0.8 green:0.1 blue:0.3 alpha:1];
    pasteboard.type = @"NSColor";
    pasteboard.value = color;
    drag.draggingPasteboard = pasteboard;
    drag.draggingSourceOperationMask = 4;
    if ([well draggingEntered:drag] != 4 || ![well performDragOperation:drag] ||
        well.color.redComponent != color.redComponent)
        return 3;
    drag.draggingSourceOperationMask = 1;
    if ([well draggingEntered:drag] != 0)
        return 4;

    [NSColorPanel setPickerMask:0xff];
    return 0;
}
