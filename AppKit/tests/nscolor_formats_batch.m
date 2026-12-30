// SPDX-License-Identifier: MIT
#import <AppKit/NSColorList.h>
#import <AppKit/NSColorPanel.h>
#import <AppKit/NSColorWell.h>
#import <AppKit/NSPasteboard.h>
#import <Foundation/NSData.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSFileManager.h>
#import <Foundation/NSPropertyListSerialization.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>
#import <Foundation/NSUserDefaults.h>

@interface PearsColorFormatPasteboard : NSPasteboard
@property (nonatomic, strong) id value;
- (NSString *)availableTypeFromArray:(NSArray *)types;
- (id)propertyListForType:(NSString *)type;
@end
@implementation PearsColorFormatPasteboard
- (NSString *)availableTypeFromArray:(NSArray *)types
{
    return [types containsObject:@"NSColor"] ? @"NSColor" : nil;
}
- (id)propertyListForType:(NSString *)type
{
    return [type isEqualToString:@"NSColor"] ? self.value : nil;
}
@end

@interface PearsColorFormatDrag : NSObject
@property (nonatomic, strong) NSPasteboard *draggingPasteboard;
@property (nonatomic) unsigned long long draggingSourceOperationMask;
@end
@implementation PearsColorFormatDrag
@end

int main(void)
{
    NSString *path = @"/tmp/pears-color-formats-batch.plist";
    NSDictionary *plist = @{
        @"colors": @{
            @"Hex color": @"#336699CC",
            @"Array color": @[@0.2, @0.4, @0.6]
        }
    };
    NSError *error = nil;
    NSData *data = [NSPropertyListSerialization dataWithPropertyList:plist
        format:NSPropertyListBinaryFormat_v1_0 options:0 error:&error];
    if (data == nil || ![data writeToFile:path options:NSDataWritingAtomic
        error:&error])
        return 1;
    NSColorList *list = [[NSColorList alloc] initWithName:@"Binary color fixture"
        fromFile:path];
    NSColor *hex = [list colorWithKey:@"Hex color"];
    if (list == nil || list.allKeys.count != 2 || hex == nil ||
        hex.redComponent < 0.199 || hex.redComponent > 0.201 ||
        hex.alphaComponent < 0.799 || hex.alphaComponent > 0.801 ||
        [list colorWithKey:@"Array color"].alphaComponent != 1.0)
        return 2;

    NSColorPanel *panel = [NSColorPanel sharedColorPanel];
    panel.mode = NSColorPanelModeWheel;
    if ([[NSUserDefaults standardUserDefaults] integerForKey:@"NSColorPanelMode"] !=
        NSColorPanelModeWheel)
        return 3;
    NSColorWell *well = [[NSColorWell alloc]
        initWithFrame:NSMakeRect(0, 0, 24, 24)];
    well.supportsAlpha = YES;
    [well activate:YES];
    NSColor *selection = [NSColor colorWithCalibratedRed:0.71 green:0.22
        blue:0.13 alpha:0.8];
    PearsColorFormatPasteboard *pasteboard =
        [[PearsColorFormatPasteboard alloc] init];
    pasteboard.value = selection;
    PearsColorFormatDrag *drag = [[PearsColorFormatDrag alloc] init];
    drag.draggingPasteboard = pasteboard;
    drag.draggingSourceOperationMask = 4;
    if ([well draggingEntered:drag] != 4 || ![well performDragOperation:drag] ||
        well.color.redComponent != selection.redComponent ||
        panel.color.redComponent != selection.redComponent)
        return 4;

    [well deactivate];
    [[NSFileManager defaultManager] removeItemAtPath:path error:NULL];
    return 0;
}
