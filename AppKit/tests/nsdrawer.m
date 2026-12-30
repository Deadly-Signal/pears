// SPDX-License-Identifier: MIT
#import <AppKit/NSDrawer.h>
#import <Foundation/NSObject.h>

@interface NSDrawerFixtureDelegate : NSObject <NSDrawerDelegate>
@property(nonatomic) BOOL allowOpen;
@property(nonatomic) BOOL allowClose;
@property(nonatomic) NSUInteger opened;
@property(nonatomic) NSUInteger closed;
@property(nonatomic) BOOL closeDuringWillOpen;
@property(nonatomic) BOOL openDuringWillClose;
@property(nonatomic) NSUInteger willOpen;
@property(nonatomic) NSUInteger willClose;
@end

@implementation NSDrawerFixtureDelegate
- (BOOL)drawerShouldOpen:(id)drawer { (void)drawer; return self.allowOpen; }
- (BOOL)drawerShouldClose:(id)drawer { (void)drawer; return self.allowClose; }
- (void)drawerWillOpen:(NSDrawer *)drawer {
    self.willOpen += 1;
    if (self.closeDuringWillOpen) [drawer close];
}
- (void)drawerDidOpen:(id)drawer { (void)drawer; self.opened += 1; }
- (void)drawerWillClose:(NSDrawer *)drawer {
    self.willClose += 1;
    if (self.openDuringWillClose) [drawer open];
}
- (void)drawerDidClose:(id)drawer { (void)drawer; self.closed += 1; }
@end

int main(void) {
    NSDrawer *drawer = [[NSDrawer alloc] initWithContentSize:NSMakeSize(240.0, 180.0)
                                               preferredEdge:NSDrawerMaxX];
    NSDrawerFixtureDelegate *delegate = [[NSDrawerFixtureDelegate alloc] init];
    delegate.allowOpen = NO;
    delegate.allowClose = NO;
    drawer.delegate = delegate;
    [drawer open];
    if (drawer.state != NSDrawerClosedState || drawer.isOpen) return 1;
    delegate.allowOpen = YES;
    [drawer openOnEdge:NSDrawerMinY];
    if (drawer.state != NSDrawerOpenState || drawer.edge != NSDrawerMinY ||
        delegate.opened != 1 || drawer.contentSize.width != 240.0) return 2;
    [drawer close];
    if (drawer.state != NSDrawerOpenState || delegate.closed != 0) return 3;
    delegate.allowClose = YES;
    [drawer toggle:nil];
    if (drawer.state != NSDrawerClosedState || delegate.closed != 1) return 4;
    drawer.leadingOffset = 12.0;
    drawer.trailingOffset = 8.0;
    if (drawer.leadingOffset != 12.0 || drawer.trailingOffset != 8.0) return 5;
    drawer.minContentSize = NSMakeSize(100.0, 80.0);
    drawer.maxContentSize = NSMakeSize(300.0, 200.0);
    drawer.contentSize = NSMakeSize(40.0, 240.0);
    if (drawer.contentSize.width != 100.0 || drawer.contentSize.height != 200.0)
        return 6;
    drawer.contentSize = NSMakeSize(-1.0, 120.0);
    if (drawer.contentSize.width != 100.0 || drawer.contentSize.height != 120.0)
        return 7;
    drawer.maxContentSize = NSMakeSize(50.0, 60.0);
    if (drawer.maxContentSize.width != 100.0 || drawer.maxContentSize.height != 80.0 ||
        drawer.contentSize.width != 100.0 || drawer.contentSize.height != 80.0)
        return 8;
    delegate.closeDuringWillOpen = YES;
    [drawer open];
    if (drawer.state != NSDrawerClosedState || delegate.opened != 1 ||
        delegate.willOpen != 2 || delegate.closed != 2) return 9;
    delegate.closeDuringWillOpen = NO;
    [drawer open];
    if (drawer.state != NSDrawerOpenState || delegate.opened != 2) return 10;
    delegate.openDuringWillClose = YES;
    [drawer close];
    if (drawer.state != NSDrawerOpenState || delegate.closed != 2 ||
        delegate.opened != 3) return 11;
    return 0;
}
