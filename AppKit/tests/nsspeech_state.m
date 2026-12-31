// SPDX-License-Identifier: MIT
#import <AppKit/NSSpeechSynthesizer.h>
#import <AppKit/NSSpeechRecognizer.h>

@interface SpeechTestDelegate : NSObject <NSSpeechSynthesizerDelegate>
@property BOOL called;
@property BOOL finished;
@end
@implementation SpeechTestDelegate
- (void)speechSynthesizer:(NSSpeechSynthesizer *)sender didFinishSpeaking:(BOOL)finished
{
    (void)sender;
    self.called = YES;
    self.finished = finished;
}
@end

int main(void)
{
    NSSpeechSynthesizer *synth = [[NSSpeechSynthesizer alloc] initWithVoice:@"test.voice"];
    if (synth == nil || ![synth.voice isEqualToString:@"test.voice"] ||
        synth.volume != 1.0f || synth.rate != 180.0f)
        return 1;
    SpeechTestDelegate *delegate = [[SpeechTestDelegate alloc] init];
    synth.delegate = delegate;
    synth.volume = 2.0f;
    if (synth.volume != 1.0f || ![synth startSpeakingString:@"hello"] ||
        !synth.isSpeaking || [synth startSpeakingString:@"again"])
        return 2;
    [synth pauseSpeakingAtBoundary:NSSpeechWordBoundary];
    [synth continueSpeaking];
    [synth stopSpeaking];
    if (synth.isSpeaking || !delegate.called || delegate.finished)
        return 3;

    NSSpeechRecognizer *recognizer = [[NSSpeechRecognizer alloc] init];
    recognizer.commands = @[ @"open" ];
    recognizer.displayedCommandsTitle = @"Commands";
    recognizer.listensWhenAppropriate = YES;
    recognizer.blocksOtherRecognizers = YES;
    [recognizer startListening];
    if (recognizer.commands.count != 1 || !recognizer.listensInForegroundOnly ||
        !recognizer.blocksOtherRecognizers ||
        ![recognizer.displayedCommandsTitle isEqualToString:@"Commands"])
        return 4;
    [recognizer stopListening];
    return 0;
}
