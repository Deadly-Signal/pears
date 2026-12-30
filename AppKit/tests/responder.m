// SPDX-License-Identifier: MIT
#import <AppKit/NSResponder.h>
#import <AppKit/NSView.h>
#import <AppKit/NSEvent.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSString.h>
#include <stdio.h>

@interface NSEvent (PearsResponderEventFixture)
- (instancetype)initPearsWithType:(NSEventType)type keyCode:(unsigned short)keyCode;
- (void)pearsSetCharacters:(NSString *)characters
    charactersIgnoringModifiers:(NSString *)unmodified isARepeat:(BOOL)isARepeat;
@end

@interface NSResponder (PearsTestMarker)
- (BOOL)pearsStandaloneResponder;
- (BOOL)performKeyEquivalent:(NSEvent *)event;
@end

@interface RecordingResponder : NSResponder
@property (nonatomic, strong) NSEvent *receivedEvent;
@property (nonatomic) SEL unhandledSelector;
@property (nonatomic, strong) id receivedSender;
@property (nonatomic) BOOL handledKeyEquivalent;
@end

@implementation RecordingResponder
- (void)keyDown:(NSEvent *)event { self.receivedEvent = event; }
- (void)noResponderFor:(SEL)selector { self.unhandledSelector = selector; }
- (void)recordAction:(id)sender { self.receivedSender = sender; }
- (BOOL)performKeyEquivalent:(NSEvent *)event
{
    (void)event;
    return self.handledKeyEquivalent;
}
@end

int main(void)
{
    @autoreleasepool {
        NSResponder *first = [NSResponder new];
        NSResponder *middle = [NSResponder new];
        NSEvent *event = [[NSEvent alloc] initPearsWithType:NSEventTypeKeyDown keyCode:12];
        [event pearsSetCharacters:@"A" charactersIgnoringModifiers:@"a" isARepeat:YES];
        if (event.type != NSEventTypeKeyDown || event.keyCode != 12 ||
            ![event.characters isEqualToString:@"A"] ||
            ![event.charactersIgnoringModifiers isEqualToString:@"a"] ||
            !event.isARepeat)
            return 11;
        if (![first respondsToSelector:@selector(pearsStandaloneResponder)] ||
            ![first pearsStandaloneResponder]) {
            puts("PearsResponder: FAIL wrong NSResponder implementation");
            return 3;
        }
        first.nextResponder = middle;
        @autoreleasepool {
            RecordingResponder *last = [RecordingResponder new];
            middle.nextResponder = last;
            [first keyDown:event];
            [first keyUp:event];
            NSObject *sender = [NSObject new];
            if (last.receivedEvent != event || last.unhandledSelector != @selector(keyUp:) ||
                [first performKeyEquivalent:event] ||
                [last performKeyEquivalent:event] ||
                ![first tryToPerform:@selector(recordAction:) with:sender] ||
                last.receivedSender != sender ||
                [first supplementalTargetForAction:@selector(recordAction:) sender:sender] != nil ||
                [first tryToPerform:@selector(responderFixtureMissingAction) with:nil])
                return 1;
            last.handledKeyEquivalent = YES;
            if (![last performKeyEquivalent:event])
                return 13;
        }
        if (middle.nextResponder != nil || first.nextResponder != middle ||
            first.acceptsFirstResponder || !first.becomeFirstResponder ||
            !first.resignFirstResponder)
            return 2;
        NSResponder *replacement = [NSResponder new];
        first.nextResponder = replacement;
        if (first.nextResponder != replacement || middle.nextResponder != nil)
            return 9;
        first.nextResponder = nil;
        if (first.nextResponder != nil)
            return 10;
        NSResponder *cycleA = [NSResponder new];
        NSResponder *cycleB = [NSResponder new];
        NSResponder *cycleC = [NSResponder new];
        cycleA.nextResponder = cycleB;
        cycleB.nextResponder = cycleC;
        cycleC.nextResponder = cycleA;
        if (cycleC.nextResponder != nil || cycleA.nextResponder != cycleB ||
            cycleB.nextResponder != cycleC)
            return 12;
        cycleA.nextResponder = nil;
        cycleB.nextResponder = nil;
        NSView *view = [[NSView alloc] initWithFrame:NSMakeRect(12, 24, 360, 220)];
        NSRect frame = view.frame;
        NSRect bounds = view.bounds;
        NSView *empty = [NSView new];
        if (frame.origin.x != 12 || frame.origin.y != 24 ||
            frame.size.width != 360 || frame.size.height != 220 ||
            bounds.origin.x != 0 || bounds.origin.y != 0 ||
            bounds.size.width != 360 || bounds.size.height != 220 ||
            empty.bounds.size.width != 0 || empty.bounds.size.height != 0)
            return 4;
        NSView *parent = [NSView new];
        NSView *other = [NSView new];
        [parent addSubview:view];
        NSArray<NSView *> *snapshot = parent.subviews;
        [parent addSubview:view];
        if (view.superview != parent || view.nextResponder != parent ||
            parent.subviews.count != 1 || parent.subviews[0] != view)
            return 5;
        [view addSubview:parent];
        if (parent.superview != nil || view.subviews.count != 0)
            return 6;
        [other addSubview:view];
        if (parent.subviews.count != 0 || other.subviews.count != 1 ||
            view.superview != other || view.nextResponder != other ||
            snapshot.count != 1 || snapshot[0] != view)
            return 7;
        [view removeFromSuperview];
        if (view.superview != nil || view.nextResponder != nil || other.subviews.count != 0)
            return 8;
        puts("PearsResponder: PASS forwarding, fallback, weak links and cycle rejection");
        puts("PearsView: PASS initial frame and bounds");
        puts("PearsView: PASS hierarchy and responder links");
    }
    return 0;
}
