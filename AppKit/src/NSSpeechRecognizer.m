// SPDX-License-Identifier: MIT
#import <AppKit/NSSpeechRecognizer.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>

static char PearsSpeechRecognizerDelegateKey;

static NSMutableDictionary *PearsSpeechRecognizerState(NSSpeechRecognizer *recognizer)
{
    Ivar ivar = class_getInstanceVariable([NSSpeechRecognizer class],
                                          "_privateNSSpeechRecognizerVars");
    NSMutableDictionary *state = object_getIvar(recognizer, ivar);
    if (state == nil) {
        state = [[NSMutableDictionary alloc] init];
        object_setIvar(recognizer, ivar, state);
    }
    return state;
}

@implementation NSSpeechRecognizer
- (instancetype)init
{
    self = [super init];
    if (self != nil) {
        NSMutableDictionary *state = [[NSMutableDictionary alloc] init];
        Ivar ivar = class_getInstanceVariable([NSSpeechRecognizer class],
                                              "_privateNSSpeechRecognizerVars");
        object_setIvar(self, ivar, state);
        (void)PearsSpeechRecognizerState(self);
        PearsSpeechRecognizerState(self)[@"listening"] = @NO;
        PearsSpeechRecognizerState(self)[@"foreground"] = @NO;
        PearsSpeechRecognizerState(self)[@"blocks"] = @NO;
    }
    return self;
}
- (void)dealloc
{
    objc_setAssociatedObject(self, &PearsSpeechRecognizerDelegateKey, nil, OBJC_ASSOCIATION_ASSIGN);
}
- (id<NSSpeechRecognizerDelegate>)delegate
{
    return objc_getAssociatedObject(self, &PearsSpeechRecognizerDelegateKey);
}
- (void)setDelegate:(id<NSSpeechRecognizerDelegate>)delegate
{
    objc_setAssociatedObject(self, &PearsSpeechRecognizerDelegateKey, delegate,
                             OBJC_ASSOCIATION_ASSIGN);
}
- (NSArray *)commands { return PearsSpeechRecognizerState(self)[@"commands"]; }
- (void)setCommands:(NSArray *)commands
{
    PearsSpeechRecognizerState(self)[@"commands"] = [commands copy] ?: @[];
}
- (NSString *)displayedCommandsTitle { return PearsSpeechRecognizerState(self)[@"title"]; }
- (void)setDisplayedCommandsTitle:(NSString *)title
{
    NSMutableDictionary *state = PearsSpeechRecognizerState(self);
    if (title == nil) [state removeObjectForKey:@"title"];
    else state[@"title"] = [title copy];
}
- (BOOL)listensInForegroundOnly
{
    return [PearsSpeechRecognizerState(self)[@"foreground"] boolValue];
}
- (void)setListensInForegroundOnly:(BOOL)value
{
    PearsSpeechRecognizerState(self)[@"foreground"] = @(value);
}
- (BOOL)listensWhenAppropriate { return self.listensInForegroundOnly; }
- (void)setListensWhenAppropriate:(BOOL)value { self.listensInForegroundOnly = value; }
- (BOOL)blocksOtherRecognizers
{
    return [PearsSpeechRecognizerState(self)[@"blocks"] boolValue];
}
- (void)setBlocksOtherRecognizers:(BOOL)value
{
    PearsSpeechRecognizerState(self)[@"blocks"] = @(value);
}
- (void)startListening { PearsSpeechRecognizerState(self)[@"listening"] = @YES; }
- (void)stopListening { PearsSpeechRecognizerState(self)[@"listening"] = @NO; }
@end
