// SPDX-License-Identifier: MIT
#import <AppKit/NSThemeDocumentButton.h>

@implementation NSThemeDocumentButton
- (signed char)documentEdited { return _documentEdited ? 1 : 0; }
- (void)setDocumentEdited:(signed char)edited
{
    _documentEdited = edited != 0;
    [self setNeedsDisplay:YES];
}
- (signed char)isMenuVisible { return _menuVisible ? 1 : 0; }
- (void)setMenuVisible:(signed char)visible
{
    _menuVisible = visible != 0;
    [self setNeedsDisplay:YES];
}
- (signed char)isPopupVisible { return [self isMenuVisible]; }
- (void)showPopup
{
    // TODO: Present a path menu once the window backend provides ownership and
    // tracking; keep visibility truthful rather than fabricating a popup.
}
- (void)rightMouseDown:(NSEvent *)event
{
    [self showPopup];
    (void)event;
}
@end
