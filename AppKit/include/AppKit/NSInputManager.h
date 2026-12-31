// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSRange.h>
#import <CoreGraphics/CGGeometry.h>

@class NSString;
@class NSImage;
@protocol NSTextInput <NSObject>
@end

@interface NSInputManager : NSObject <NSTextInput> {
@private
    id _currentClient;
    id _server;
    id _bundleObj;
    id _keybindings;
    NSString *_trueName;
    NSString *_connectionName;
    NSString *_hostName;
    NSString *_procToExec;
    NSString *_visibleName;
    NSString *_bundleName;
    NSString *_language;
    NSImage *_image;
    unsigned int _flags;
    NSString *_keyBindingsName;
}
+ (id)currentInputManager;
+ (void)setCurrentInputManager:(id)manager;
+ (void)cycleToNextInputLanguage:(id)sender;
+ (void)cycleToNextInputServerInLanguage:(id)sender;
+ (void)installInputManagerMenu:(id)menu;
+ (BOOL)worksWhenModal;
- (instancetype)initWithName:(NSString *)name host:(NSString *)host;
- (BOOL)isEnabled;
- (NSString *)language;
- (NSString *)localizedInputManagerName;
- (NSImage *)image;
- (id)bundleObject;
- (id)server;
- (id)_currentClient;
- (id)_keyBindingManager;
- (NSString *)_trueName;
- (void)_setCurrentClient:(id)client;
- (BOOL)_setActivationState:(BOOL)state;
- (BOOL)_isActivated;
- (void)_activateServer;
- (void)_loadBundle;
- (void)_loadKeyboardBindings;
- (BOOL)_validateBundleSecurity;
- (void)_senderIsInvalid:(id)sender;
- (void)_terminate;
- (void)activateInputManagerFromMenu:(id)sender;
- (void)doCommandBySelector:(SEL)selector;
- (void)doCommandBySelector:(SEL)selector client:(id)client;
- (id)attributedSubstringFromRange:(NSRange)range;
- (NSUInteger)characterIndexForPoint:(CGPoint)point;
- (NSInteger)conversationIdentifier;
- (CGRect)firstRectForCharacterRange:(NSRange)range;
- (void)getMarkedText:(id *)text selectedRange:(NSRange *)range;
- (NSRange)selectedRange;
- (BOOL)hasMarkedText;
- (NSArray *)validAttributesForMarkedText;
- (void)insertText:(id)text client:(id)client;
- (void)markedTextAbandoned:(id)sender;
- (void)markedTextSelectionChanged:(NSRange)range client:(id)client;
- (void)setMarkedText:(id)text selectedRange:(NSRange)range;
- (BOOL)handleMouseEvent:(id)event;
- (NSRange)markedRange;
- (void)insertText:(id)text;
- (void)insertText:(id)text replacementRange:(NSRange)range;
- (void)setMarkedText:(id)text selectionRange:(NSRange)range replacementRange:(NSRange)replacement;
- (void)unmarkText;
@end
