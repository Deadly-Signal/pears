// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSRange.h>
#import <CoreGraphics/CGGeometry.h>

@class NSString;
@interface NSInputServer : NSObject {
@private
    NSString *_name;
    id _delegate;
}
- (instancetype)initWithDelegate:(id)delegate name:(NSString *)name;
- (BOOL)canBeDisabled;
- (BOOL)wantsToDelayTextChangeNotifications;
- (BOOL)wantsToHandleMouseEvents;
- (BOOL)wantsToInterpretAllKeystrokes;
- (void)doCommandBySelector:(SEL)selector client:(id)client;
- (void)insertText:(id)text client:(id)client;
- (void)markedTextAbandoned:(id)client;
- (void)markedTextSelectionChanged:(NSRange)range client:(id)client;
- (void)inputClientBecomeActive:(id)client;
- (void)inputClientResignActive:(id)client;
- (void)inputClientEnabled:(id)client;
- (void)inputClientDisabled:(id)client;
- (void)_inputClientChangedStatus:(id)status inputClient:(id)client;
- (void)activeConversationWillChange:(id)sender fromOldConversation:(NSInteger)conversation;
- (void)activeConversationChanged:(id)sender toNewConversation:(NSInteger)conversation;
- (void)cancelInput:(id)sender conversation:(NSInteger)conversation;
- (void)terminate:(id)sender;
- (void)senderDidBecomeActive:(id)sender;
- (void)senderDidResignActive:(id)sender;
- (void)setActivated:(BOOL)activated sender:(id)sender;
- (BOOL)mouseDownOnCharacterIndex:(NSUInteger)index atCoordinate:(CGPoint)point withModifier:(NSUInteger)modifier client:(id)client;
- (BOOL)mouseDraggedOnCharacterIndex:(NSUInteger)index atCoordinate:(CGPoint)point withModifier:(NSUInteger)modifier client:(id)client;
- (void)mouseUpOnCharacterIndex:(NSUInteger)index atCoordinate:(CGPoint)point withModifier:(NSUInteger)modifier client:(id)client;
@end
