// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSString.h>
#import <Foundation/NSGeometry.h>

@class NSArray, NSMutableArray, NSAttributedString, NSButton, NSImage;
@class NSImageView, NSStackView, NSTextField, NSView, NSWindow, _NSAlertPanel;

enum {
    NSAlertFirstButtonReturn = 1000,
    NSAlertSecondButtonReturn = 1001,
    NSAlertThirdButtonReturn = 1002,
};

enum {
    NSWarningAlertStyle = 0,
    NSInformationalAlertStyle = 1,
    NSCriticalAlertStyle = 2,
};

// Keep Tahoe's ivar order: the final slot is at 0x138 and the instance size
// is 320 bytes on x86-64.
@interface NSAlert : NSObject {
@private
    NSTextField *_informationField;
    NSButton *_first;
    NSButton *_second;
    NSButton *_third;
    NSMutableArray *_buttons;
    NSMutableArray *_textFields;
    _NSAlertPanel *_panel;
    NSTextField *_messageField;
    NSImageView *_imageView;
    struct { double width, height; } _minButtonSize;
    double _buttonSpacing;
    double _buttonPadding;
    double _messagePadding;
    double _buttonSpacingMaxX;
    double _buttonSpacingY;
    id _modalDelegate;
    NSWindow *_docWindow;
    SEL _didEndSelector;
    SEL _didDismissSelector;
    NSImage *_unbadgedImage;
    struct { double width, height; } _defaultPanelSize;
    NSButton *_helpButton;
    __weak id _delegate;
    unsigned long long _alertStyle;
    id _helpAnchor;
    signed char _layoutDone;
    signed char _showsHelp;
    signed char _showsSuppressionButton;
    NSButton *_suppressionButton;
    NSView *_accessoryView;
    NSStackView *_buttonStack;
    NSView *_inputTextFieldsContainerView;
    double _minPanelWidth;
    unsigned long long _presentationStyle;
    unsigned long long _contentAlignment;
    unsigned long long _layoutStyle;
    unsigned long long _imageStyle;
    id _completionHandler;
    id _gameControllerAssertion;
}

+ (instancetype)alertWithError:(id)error;
+ (instancetype)alertWithMessageText:(NSString *)text
                      defaultButton:(NSString *)defaultButton
                    alternateButton:(NSString *)alternateButton
                        otherButton:(NSString *)otherButton
       informativeTextWithFormat:(NSString *)format, ...;
- (instancetype)init;
@property (nonatomic, copy) NSString *messageText;
@property (nonatomic, copy) NSString *informativeText;
@property (nonatomic, retain) NSImage *icon;
@property (nonatomic, readonly, copy) NSArray *buttons;
@property (nonatomic) unsigned long long alertStyle;
@property (nonatomic) signed char showsHelp;
@property (nonatomic, copy) NSString *helpAnchor;
@property (nonatomic, weak) id delegate;
@property (nonatomic, retain) NSView *accessoryView;
@property (nonatomic) signed char showsSuppressionButton;
@property (nonatomic, readonly) NSButton *suppressionButton;
@property (nonatomic, readonly) NSWindow *window;
@property (nonatomic, copy) NSAttributedString *attributedMessageText;
@property (nonatomic, copy) NSAttributedString *attributedInformativeText;
- (NSButton *)addButtonWithTitle:(NSString *)title;
- (long long)runModal;
- (void)beginSheetModalForWindow:(NSWindow *)window
               completionHandler:(void (^)(long long returnCode))handler;
- (void)layout;
@end
