// SPDX-License-Identifier: MIT
#import <AppKit/NSThemeWidget.h>
#import <AppKit/NSThemeWidgetCell.h>

@implementation _NSThemeWidget
- (instancetype)initWithButtonID:(long long)buttonID {
    self = [super initWithFrame:NSZeroRect];
    if (self) {
        [self setCell:[[_NSThemeWidgetCell alloc] initTextCell:@""]];
        [(_NSThemeWidgetCell *)self.cell setButtonID:buttonID];
    }
    return self;
}
- (void)update { [self setNeedsDisplay:YES]; }
@end
