// SPDX-License-Identifier: MIT
#import <AppKit/NSDrawer.h>
#import <AppKit/NSView.h>
#import <AppKit/NSWindow.h>
#import <Foundation/NSObject.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSUserDefaults.h>
#include <math.h>

@interface NSDrawerStateDelegate : NSObject <NSDrawerDelegate>
@property(nonatomic) NSUInteger willOpenCount;
@property(nonatomic) NSUInteger didOpenCount;
@property(nonatomic) NSUInteger willCloseCount;
@property(nonatomic) NSUInteger didCloseCount;
@end

@implementation NSDrawerStateDelegate
- (void)drawerWillOpen:(id)drawer { (void)drawer; self.willOpenCount++; }
- (void)drawerDidOpen:(id)drawer { (void)drawer; self.didOpenCount++; }
- (void)drawerWillClose:(id)drawer { (void)drawer; self.willCloseCount++; }
- (void)drawerDidClose:(id)drawer { (void)drawer; self.didCloseCount++; }
@end

int main(void) {
    NSDrawer *drawer = [[NSDrawer alloc] initWithContentSize:NSMakeSize(120, 80)
                                               preferredEdge:NSDrawerMinX];
    NSWindow *parent = [[NSWindow alloc] initWithContentRect:NSMakeRect(0, 0, 500, 400)
                                                   styleMask:0
                                                     backing:0
                                                       defer:NO];
    NSView *parentView = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 500, 400)];
    NSView *content = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 20, 20)];
    NSDrawerStateDelegate *delegate = [[NSDrawerStateDelegate alloc] init];
    parent.contentView = parentView;
    drawer.parentWindow = parent;
    drawer.contentView = content;
    drawer.name = @"nsdrawer_state_fixture";
    if (![drawer.name isEqualToString:@"nsdrawer_state_fixture"])
        return 8;
    drawer.delegate = delegate;
    drawer.leadingOffset = 30;
    drawer.trailingOffset = 40;
    [drawer open];
    if (!drawer.isOpen || drawer.edge != NSDrawerMinX ||
        drawer.parentWindow != parent || content.frame.size.width != 120 ||
        content.frame.size.height != 80 || delegate.willOpenCount != 1 ||
        delegate.didOpenCount != 1) return 1;

    [drawer openOnEdge:NSDrawerMaxY];
    if (drawer.edge != NSDrawerMinX || delegate.willOpenCount != 1) return 2;
    drawer.preferredEdge = NSDrawerMaxY;
    [drawer close];
    if (drawer.state != NSDrawerClosedState || delegate.willCloseCount != 1 ||
        delegate.didCloseCount != 1) return 3;
    NSNumber *savedPercentage = [[NSUserDefaults standardUserDefaults]
        objectForKey:@"NSDrawerOpenPercentage.nsdrawer_state_fixture"];
    if (fabs(savedPercentage.doubleValue - 1.0) > 0.001)
        return 9;
    [drawer open];
    if (drawer.edge != NSDrawerMaxY || content.frame.size.width != 430 ||
        content.frame.size.height != 80) return 4;
    [drawer toggle:nil];
    if (drawer.state != NSDrawerClosedState || delegate.didCloseCount != 2) return 5;

    NSView *replacement = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 70, 60)];
    drawer.contentView = replacement;
    if (drawer.contentView != replacement || drawer.contentSize.width != 70 ||
        drawer.contentSize.height != 60) return 6;
    drawer.minContentSize = NSMakeSize(90, 75);
    drawer.maxContentSize = NSMakeSize(110, 85);
    drawer.contentSize = NSMakeSize(500, 10);
    if (drawer.contentSize.width != 110 || drawer.contentSize.height != 75 ||
        replacement.frame.size.width != 110 ||
        replacement.frame.size.height != 75) return 10;
    drawer.contentSize = NSMakeSize(70, 90);
    if (drawer.contentSize.width != 90 || drawer.contentSize.height != 85)
        return 11;
    drawer.parentWindow = nil;
    if (drawer.parentWindow != nil) return 7;
    return 0;
}
