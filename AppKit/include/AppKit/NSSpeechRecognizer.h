// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSString.h>
#import <Foundation/NSArray.h>

@protocol NSSpeechRecognizerDelegate;

@interface NSSpeechRecognizer : NSObject {
@private
    id _privateNSSpeechRecognizerVars;
}
- (instancetype)init;
@property (weak) id<NSSpeechRecognizerDelegate> delegate;
@property (copy) NSArray *commands;
@property (copy) NSString *displayedCommandsTitle;
@property BOOL listensInForegroundOnly;
@property BOOL listensWhenAppropriate;
@property BOOL blocksOtherRecognizers;
- (void)startListening;
- (void)stopListening;
@end

@protocol NSSpeechRecognizerDelegate <NSObject>
@optional
- (void)speechRecognizer:(NSSpeechRecognizer *)sender didRecognizeCommand:(id)command;
@end
