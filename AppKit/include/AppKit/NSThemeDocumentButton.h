// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSButton.h>

@class NSEvent;
@interface NSThemeDocumentButton : NSButton {
@private
    id _icon;
    unsigned int _documentEdited:1;
    unsigned int _menuVisible:1;
    unsigned int _ignoreRentry:1;
    unsigned int _isObservingIconAppearance:1;
}
@property(getter=isMenuVisible) signed char menuVisible;
@property(readonly) signed char isPopupVisible;
- (signed char)documentEdited;
- (void)setDocumentEdited:(signed char)edited;
- (void)showPopup;
@end
