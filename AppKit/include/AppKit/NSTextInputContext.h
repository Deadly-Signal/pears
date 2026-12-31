// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSRange.h>

@class NSArray;
@class NSString;
@protocol NSTextInputClient <NSObject>
@end

@interface NSTextInputContext : NSObject {
@private
    id _tiTextInputTraits;
    id _client;
    NSArray *_inputLocales;
    void *_documentID;
    id _keyBindings;
    id _keyBindingManager;
    struct { double a, b, c, d, tx, ty; } _documentStateScrollingTransform;
    NSString *_commandCharacters;
    long long _documentRefcon;
    id _auxiliary;
    struct { unsigned int _acceptsGlyphInfo:1; unsigned int _secureInput:1; unsigned int _attributedString:1; unsigned int _fractionOfDistance:1; unsigned int _baselineDelta:1; unsigned int _windowLevel:1; unsigned int _drawsVertically:1; unsigned int _compatibilityMode:1; unsigned int _hasTS:1; unsigned int _hasLM:1; unsigned int _hasTLM:1; unsigned int _inputLocaleGeneration:16; unsigned int _blockTSM:1; unsigned int _keyProcess:1; unsigned int _preflight:1; unsigned int _bindingFound:1; unsigned int _unmarkbeforeinsert:1; unsigned int _completionHandlingClient:1; } _ticFlags;
    signed char _markedTextWithRoundedUnderline;
    signed char _hasMenuOpened;
    signed char _hasMarkedTextForDictation;
    id _bridgedTextTouchBarController;
    id _bridgedTextCorrectionController;
    id _bridgedTextSubstitutionController;
    id _inputContextHistory;
    id _inputMethodCandidateController;
    id _clientWindow;
    NSRange tiSelectedTextRange;
}
+ (instancetype)currentInputContext;
+ (instancetype)inputContextWithClient:(id)client;
- (instancetype)initWithClient:(id)client;
@property (nonatomic, readonly) id<NSTextInputClient> client;
- (BOOL)acceptKeyInput:(id)event;
- (BOOL)handleEvent:(id)event;
- (void)updateKeyboardInputSource;
- (NSRange)selectedRange;
- (NSRange)markedRange;
- (NSArray *)validAttributesForMarkedText;
- (BOOL)hasMarkedText;
- (void)setMarkedText:(id)text selectedRange:(NSRange)range replacementRange:(NSRange)replacement;
- (void)unmarkText;
- (void)invalidateCharacterCoordinates;
@end
