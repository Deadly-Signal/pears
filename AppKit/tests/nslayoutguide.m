// SPDX-License-Identifier: MIT
#import <AppKit/NSLayoutGuide.h>
#import <AppKit/NSView.h>
#import <Foundation/NSString.h>
#include <assert.h>

int main(void)
{
    NSLayoutGuide *guide = [[NSLayoutGuide alloc] init];
    NSView *owner = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 100, 80)];
    assert(guide != nil);
    assert(NSEqualRects(guide.frame, NSZeroRect));
    assert(NSEqualRects(guide.layoutFrame, NSZeroRect));
    assert(NSEqualRects(guide.bounds, NSZeroRect));

    guide.identifier = @"content";
    assert([guide.identifier isEqualToString:@"content"]);
    guide.frame = NSMakeRect(4, 5, 20, 30);
    assert(NSEqualRects(guide.frame, NSMakeRect(4, 5, 20, 30)));
    assert(NSEqualRects(guide.layoutFrame, guide.frame));
    assert(NSEqualRects(guide.bounds, NSMakeRect(0, 0, 20, 30)));

    guide.owningView = owner;
    assert(guide.owningView == owner);
    [guide removeFromOwningView];
    assert(guide.owningView == nil);
    return 0;
}
