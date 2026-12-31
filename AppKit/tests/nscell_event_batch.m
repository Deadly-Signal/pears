// SPDX-License-Identifier: MIT
#import <AppKit/NSActionCell.h>
#import <AppKit/NSApplication.h>
#import <AppKit/NSControl.h>
#import <AppKit/NSEvent.h>

@interface NSCellBatchApplication : NSApplication {
    NSEvent *_upEvent;
    NSUInteger _dequeues;
}
- (instancetype)initWithUpEvent:(NSEvent *)event;
@property (nonatomic, readonly) NSUInteger dequeues;
@end

@implementation NSCellBatchApplication
- (instancetype)initWithUpEvent:(NSEvent *)event
{
    self = [super init];
    if (self != nil) _upEvent = event;
    return self;
}
- (NSUInteger)dequeues { return _dequeues; }
- (NSEvent *)nextEventMatchingMask:(NSEventMask)mask
                         untilDate:(NSDate *)date
                            inMode:(NSString *)mode
                           dequeue:(BOOL)dequeue
{
    (void)mask;
    (void)date;
    (void)mode;
    if (!dequeue || _dequeues++ != 0) return nil;
    return _upEvent;
}
@end

@interface NSCellBatchTarget : NSObject
@property (nonatomic) NSUInteger calls;
- (void)activate:(id)sender;
@end

@implementation NSCellBatchTarget
- (void)activate:(id)sender
{
    (void)sender;
    self.calls++;
}
@end

int main(void)
{
    NSControl *control = [[NSControl alloc] initWithFrame:NSMakeRect(0, 0, 40, 24)];
    NSActionCell *cell = [[NSActionCell alloc] initTextCell:@"Run"];
    NSCellBatchTarget *target = [[NSCellBatchTarget alloc] init];
    NSEvent *down = [NSEvent mouseEventWithType:NSEventTypeLeftMouseDown
        location:NSMakePoint(10, 10) modifierFlags:0 timestamp:1.0
        windowNumber:0 context:nil eventNumber:1 clickCount:1 pressure:1.0];
    NSEvent *up = [NSEvent mouseEventWithType:NSEventTypeLeftMouseUp
        location:NSMakePoint(10, 10) modifierFlags:0 timestamp:1.1
        windowNumber:0 context:nil eventNumber:2 clickCount:1 pressure:0.0];
    if (down == nil || up == nil) return 1;

    NSCellBatchApplication *application =
        [[NSCellBatchApplication alloc] initWithUpEvent:up];
    NSApp = application;
    cell.target = target;
    cell.action = @selector(activate:);
    control.cell = cell;
    if (![cell trackMouse:down inRect:control.bounds ofView:control untilMouseUp:YES])
        return 2;
    if (application.dequeues != 1 || target.calls != 1 || cell.isHighlighted)
        return 3;
    if (cell.controlView != control) return 4;
    return 0;
}
