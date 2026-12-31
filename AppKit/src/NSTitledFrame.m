// SPDX-License-Identifier: MIT
#import <AppKit/NSTitledFrame.h>
#import <AppKit/NSThemeDocumentButton.h>
#import <AppKit/NSWindow.h>
#import <objc/message.h>

@implementation NSTitledFrame
- (NSDocumentDragButton *)fileButton { return fileButton; }
- (NSRect)titlebarRect { return [super titlebarRect]; }
- (NSRect)contentRect { return [super contentRect]; }
- (void)tile
{
    [super tile];
    if (fileButton != nil)
        ((void (*)(id, SEL, NSPoint))objc_msgSend)((id)fileButton,
            @selector(setFrameOrigin:), NSMakePoint(8.0, MAX(0.0, NSHeight(self.bounds) - 24.0)));
}
- (void)setFrameOrigin:(NSPoint)origin
{
    [super setFrameOrigin:origin];
    [self tile];
}
@end
