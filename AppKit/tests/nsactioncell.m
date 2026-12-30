// SPDX-License-Identifier: MIT
#import <AppKit/NSActionCell.h>
#import <AppKit/NSControl.h>

@interface NSActionCell (ActionDispatchFixture)
- (BOOL)sendAction;
@end

@interface NSCell (NSActionCellBridgeFixture)
- (NSControl *)controlView;
@end

@interface NSActionCellTarget : NSObject
@property (nonatomic) NSInteger calls;
- (void)activate:(id)sender;
@end

@implementation NSActionCellTarget
- (void)activate:(id)sender
{
    (void)sender;
    self.calls++;
}
@end

int main(void)
{
    NSActionCell *cell = [[NSActionCell alloc] init];
    NSControl *control = [[NSControl alloc] init];
    NSObject *other = [[NSObject alloc] init];
    [cell setControlView:control];
    if ([cell controlView] != control) return 1;
    if ([(NSCell *)cell controlView] != control) return 2;
    [cell setControlView:other];
    if ([cell controlView] != nil) return 3;
    if ([(NSCell *)cell controlView] != nil) return 4;
    [cell setControlView:control];
    if ([cell controlView] != control) return 5;
    if ([(NSCell *)cell controlView] != control) return 6;
    [cell setControlView:nil];
    if ([cell controlView] != nil) return 7;
    if ([(NSCell *)cell controlView] != nil) return 8;

    NSActionCellTarget *controlTarget = [[NSActionCellTarget alloc] init];
    NSActionCellTarget *cellTarget = [[NSActionCellTarget alloc] init];
    [cell setTarget:cellTarget];
    if ([cell target] != cellTarget) return 9;
    [control setTarget:controlTarget];
    [control setAction:@selector(activate:)];
    [cell setControlView:control];
    [cell setAction:@selector(activate:)];
    if (![cell sendAction]) return 10;
    if (controlTarget.calls != 1 || cellTarget.calls != 0) return 11;
    [cell setTarget:cellTarget];
    if (![cell sendAction]) return 12;
    if (cellTarget.calls != 1 || controlTarget.calls != 1) return 13;
    [cell setAction:NULL];
    if ([cell sendAction]) return 14;
    return 0;
}
