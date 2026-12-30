// SPDX-License-Identifier: MIT
// Cross-link the queued NSEvent ordering, masking, peeking, and deadline API.
#import <AppKit/NSApplication.h>
#import <AppKit/NSWindow.h>
#import <Foundation/NSDate.h>

@interface NSEvent (PearsQueueFixture)
- (instancetype)initPearsWithType:(NSEventType)type keyCode:(unsigned short)keyCode;
@end
@interface NSApplication (PearsQueueFixture)
- (void)pearsQueueEvent:(NSEvent *)event forWindow:(NSWindow *)window;
- (void)pearsWindowDidBecomeKey:(NSWindow *)window;
- (void)pearsWindowDidResignKey:(NSWindow *)window;
@end

@interface KeyWindowProbe : NSObject
@property (nonatomic, weak) NSApplication *application;
@property (nonatomic) BOOL key;
@property (nonatomic) BOOL visible;
- (void)pearsSetKeyWindowFlag:(BOOL)key;
- (BOOL)isVisible;
- (BOOL)canBecomeKeyWindow;
- (void)makeKeyWindow;
@end

@implementation KeyWindowProbe
- (void)pearsSetKeyWindowFlag:(BOOL)key { self.key = key; }
- (BOOL)isVisible { return self.visible; }
- (BOOL)canBecomeKeyWindow { return YES; }
- (void)makeKeyWindow
{
    [self.application pearsWindowDidBecomeKey:(NSWindow *)self];
}
@end

static NSEventMask maskFor(NSEventType type)
{
    return 1ULL << (NSUInteger)type;
}

int main(void)
{
    NSApplication *application = [[NSApplication alloc] init];
    NSEvent *key = [[NSEvent alloc] initPearsWithType:NSEventTypeKeyDown keyCode:7];
    NSEvent *scroll = [[NSEvent alloc] initPearsWithType:NSEventTypeScrollWheel keyCode:0];
    [application postEvent:key atStart:NO];
    [application postEvent:scroll atStart:YES];

    if ([application nextEventMatchingMask:NSEventMaskAny untilDate:nil
                                    inMode:@"PearsQueueFixture" dequeue:NO] != scroll)
        return 1;
    if ([application nextEventMatchingMask:maskFor(NSEventTypeKeyDown) untilDate:nil
                                    inMode:@"PearsQueueFixture" dequeue:NO] != key)
        return 2;
    if ([application nextEventMatchingMask:maskFor(NSEventTypeKeyDown) untilDate:nil
                                    inMode:@"PearsQueueFixture" dequeue:YES] != key)
        return 3;
    if ([application nextEventMatchingMask:NSEventMaskAny untilDate:nil
                                    inMode:@"PearsQueueFixture" dequeue:YES] != scroll)
        return 4;
    if ([application nextEventMatchingMask:NSEventMaskAny
                                 untilDate:[NSDate dateWithTimeIntervalSinceNow:-1.0]
                                    inMode:@"PearsQueueFixture" dequeue:YES] != nil)
        return 5;
    NSObject *window = [[NSObject alloc] init];
    [application pearsQueueEvent:key forWindow:(NSWindow *)window];
    if (key.window != window)
        return 6;

    KeyWindowProbe *first = [[KeyWindowProbe alloc] init];
    KeyWindowProbe *second = [[KeyWindowProbe alloc] init];
    first.application = application;
    second.application = application;
    first.visible = YES;
    second.visible = YES;
    [application pearsWindowDidBecomeKey:(NSWindow *)first];
    [application pearsWindowDidBecomeKey:(NSWindow *)second];
    if (application.keyWindow != (NSWindow *)second || first.key || !second.key)
        return 7;
    [application pearsWindowDidResignKey:(NSWindow *)second];
    return application.keyWindow == (NSWindow *)first && first.key && !second.key
        ? 0 : 8;
}
