// SPDX-License-Identifier: MIT
#import <AppKit/NSColorList.h>
#import <AppKit/NSColorPanel.h>
#import <AppKit/NSColorWell.h>
#import <AppKit/NSPasteboard.h>
#import <Foundation/NSFileManager.h>
#import <Foundation/NSString.h>

@interface PearsColorBatchPasteboard : NSPasteboard
@property (nonatomic, copy) NSString *type;
@property (nonatomic, strong) id value;
- (NSString *)availableTypeFromArray:(NSArray *)types;
- (id)propertyListForType:(NSString *)type;
@end
@implementation PearsColorBatchPasteboard
- (NSString *)availableTypeFromArray:(NSArray *)types
{
    return [types containsObject:self.type] ? self.type : nil;
}
- (id)propertyListForType:(NSString *)type
{
    return [type isEqualToString:self.type] ? self.value : nil;
}
@end

@interface PearsColorBatchDrag : NSObject
@property (nonatomic, strong) NSPasteboard *draggingPasteboard;
@property (nonatomic) unsigned long long draggingSourceOperationMask;
@end
@implementation PearsColorBatchDrag
@end

int main(void)
{
    NSString *catalogPath = @"/tmp/pears-color-panel-batch.catalog";
    NSString *catalog = @"name,red,green,blue,alpha\n"
        @"Ocean,0.1,0.2,0.9,1\nSand 0.8 0.7 0.4\n";
    NSError *error = nil;
    if (![catalog writeToFile:catalogPath atomically:YES
                     encoding:NSUTF8StringEncoding error:&error])
        return 1;
    NSColorList *list = [[NSColorList alloc] initWithName:@"Batch catalog"
        fromFile:catalogPath];
    if (list == nil || list.allKeys.count != 2 ||
        [list colorWithKey:@"Sand"].alphaComponent != 1.0)
        return 2;

    NSColorList *printer = [[NSColorList alloc] initWithName:@"Printer list"];
    [NSColorList _setColorList:printer forDeviceType:@"printer"];
    if ([NSColorList _colorListNamed:@"Printer list" forDeviceType:@"printer"] != printer ||
        [NSColorList _findColorListNamed:@"Printer list" forDeviceType:@"screen"] == nil)
        return 3;

    NSColorPanel *panel = [NSColorPanel sharedColorPanel];
    panel.showsAlpha = YES;
    panel.color = [NSColor colorWithCalibratedRed:0.2 green:0.3 blue:0.4 alpha:0.25];
    if (panel.alpha < 0.24 || panel.alpha > 0.26)
        return 4;
    panel.showsAlpha = NO;
    if (panel.alpha != 1.0)
        return 5;
    [panel attachColorList:list];
    if ([NSColorPanel loadsExternalColorPickers] == NO)
        return 6;
    [NSColorPanel setLoadsExternalColorPickers:NO];
    if ([NSColorPanel loadsExternalColorPickers])
        return 7;
    [NSColorPanel setLoadsExternalColorPickers:YES];
    [panel detachColorList:list];

    NSColorWell *well = [[NSColorWell alloc] initWithFrame:NSMakeRect(0, 0, 20, 20)];
    PearsColorBatchPasteboard *pasteboard = [[PearsColorBatchPasteboard alloc] init];
    PearsColorBatchDrag *drag = [[PearsColorBatchDrag alloc] init];
    NSColor *dropped = [NSColor colorWithCalibratedRed:0.7 green:0.2 blue:0.1 alpha:1];
    pasteboard.type = @"NSColor";
    pasteboard.value = dropped;
    drag.draggingPasteboard = pasteboard;
    drag.draggingSourceOperationMask = 4;
    if ([well draggingEntered:drag] != 4 || ![well performDragOperation:drag] ||
        well.color.redComponent != dropped.redComponent)
        return 8;

    [[NSFileManager defaultManager] removeItemAtPath:catalogPath error:NULL];
    return 0;
}
