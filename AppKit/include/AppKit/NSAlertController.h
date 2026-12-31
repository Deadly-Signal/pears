// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSString.h>

@class NSArray, NSMutableArray, NSAlert, NSImage, NSWindow;

enum {
    NSAlertControllerStyleAlert = 0,
    NSAlertControllerStyleActionSheet = 1,
};

@protocol NSAlertDelegate <NSObject>
@optional
- (NSString *)alertControllerIdentifier;
@end

@interface NSAlertController : NSObject <NSAlertDelegate> {
@private
    NSAlert *_alert;
    NSMutableArray *_actions;
    NSMutableArray *_textFields;
    NSString *_identifier;
    long long _suppressedButtonState;
    signed char _showsSuppressionButton;
    NSString *_suppressionText;
    NSString *_title;
    NSString *_message;
    long long _preferredStyle;
    NSImage *_image;
    id _helpHandler;
}
+ (void)resetSuppressedAlertControllers;
+ (void)resetSuppressedAlertControllerWithIdentifier:(NSString *)identifier;
+ (signed char)shouldSuppressAlertControllerWithIdentifier:(NSString *)identifier;
+ (instancetype)alertControllerWithTitle:(NSString *)title
                                  message:(NSString *)message
                           preferredStyle:(long long)style;
- (instancetype)init;
- (void)addAction:(id)action;
- (id)addTextFieldWithTitle:(NSString *)title configurationHandler:(id)handler;
- (id)addSecureTextFieldWithTitle:(NSString *)title configurationHandler:(id)handler;
- (void)beginModalForParentWindow:(NSWindow *)window;
- (void)dismiss;
- (signed char)alertShowHelp:(id)help;
- (NSString *)messageText;
- (void)setMessageText:(NSString *)text;
- (id)_actionForModalResponse:(long long)response;
- (void)_configureAlert:(NSAlert *)alert;
- (NSAlert *)_newAlert;
- (void)_show;
@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, readonly) NSAlert *alert;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *message;
@property (nonatomic, copy) NSString *messageText;
@property (nonatomic, copy) NSString *informativeText;
@property (nonatomic, retain) NSImage *image;
@property (nonatomic) long long preferredStyle;
@property (nonatomic) long long suppressedButtonState;
@property (nonatomic, readonly, copy) NSArray *actions;
@property (nonatomic, readonly, copy) NSArray *textFields;
@property (nonatomic, copy) id helpHandler;
@property (nonatomic) signed char showsSuppressionButton;
@property (nonatomic, copy) NSString *suppressionText;
@property (nonatomic, getter=isSuppressed) signed char suppressed;
@end
