// SPDX-License-Identifier: MIT
#import <AppKit/NSPathControl.h>
#import <AppKit/NSEvent.h>
#import <Foundation/NSURL.h>
#include <assert.h>

@interface NSPathControlItem (InteractionURLFixture)
- (void)setURL:(NSURL *)URL;
@end

@interface NSPathControlEvent : NSEvent {
    NSPoint point;
    long long clicks;
}
- (instancetype)initAt:(NSPoint)value clicks:(long long)count;
@end
@implementation NSPathControlEvent
- (instancetype)initAt:(NSPoint)value clicks:(long long)count
{
    self = [super init];
    if (self != nil) { point = value; clicks = count; }
    return self;
}
- (NSPoint)locationInWindow { return point; }
- (long long)clickCount { return clicks; }
@end

@interface NSPathControlActionProbe : NSObject
@property (nonatomic) NSUInteger count;
- (void)activate:(id)sender;
@end
@implementation NSPathControlActionProbe
- (void)activate:(id)sender { (void)sender; self.count++; }
@end

int main(void)
{
    NSPathControl *control = [[NSPathControl alloc]
        initWithFrame:NSMakeRect(0, 0, 180, 24)];
    NSPathControlItem *item = [[NSPathControlItem alloc] init];
    item.URL = [NSURL fileURLWithPath:@"/tmp/item"];
    item.title = @"Component";
    control.pathItems = @[item];
    NSPathControlActionProbe *probe = [[NSPathControlActionProbe alloc] init];
    control.target = probe;
    control.action = @selector(activate:);
    [control mouseDown:[[NSPathControlEvent alloc]
        initAt:NSMakePoint(12, 12) clicks:1]];
    [control mouseUp:[[NSPathControlEvent alloc]
        initAt:NSMakePoint(12, 12) clicks:1]];
    assert(probe.count == 1 && control.clickedPathItem == item);
    [control mouseDown:[[NSPathControlEvent alloc]
        initAt:NSMakePoint(12, 12) clicks:1]];
    [control mouseUp:[[NSPathControlEvent alloc]
        initAt:NSMakePoint(179, 12) clicks:1]];
    assert(probe.count == 1);
    [control mouseDown:[[NSPathControlEvent alloc]
        initAt:NSMakePoint(12, 30) clicks:1]];
    assert(probe.count == 1);
    return 0;
}
