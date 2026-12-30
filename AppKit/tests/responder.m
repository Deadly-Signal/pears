// SPDX-License-Identifier: MIT
#import <AppKit/NSResponder.h>
#import <AppKit/NSView.h>
#import <Foundation/NSArray.h>
#include <stdio.h>

@interface NSResponder (PearsTestMarker)
- (BOOL)pearsStandaloneResponder;
@end

@interface RecordingResponder : NSResponder
@property (nonatomic, strong) NSEvent *receivedEvent;
@property (nonatomic) SEL unhandledSelector;
@end

@implementation RecordingResponder
- (void)keyDown:(NSEvent *)event { self.receivedEvent = event; }
- (void)noResponderFor:(SEL)selector { self.unhandledSelector = selector; }
@end

int main(void)
{
    @autoreleasepool {
        NSResponder *first = [NSResponder new];
        NSResponder *middle = [NSResponder new];
        NSEvent *event = (NSEvent *)[NSObject new];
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
            if (last.receivedEvent != event || last.unhandledSelector != @selector(keyUp:))
                return 1;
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
        puts("PearsResponder: PASS forwarding, fallback, weak link and replacement");
        puts("PearsView: PASS initial frame and bounds");
        puts("PearsView: PASS hierarchy and responder links");
    }
    return 0;
}
