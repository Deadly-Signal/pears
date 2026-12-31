// SPDX-License-Identifier: MIT
// Minimal input-context forwarding without an input-method service.
#import <AppKit/NSTextInputContext.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>

@interface NSTextInputTestClient : NSObject
@property (nonatomic) NSRange selectedRange;
@property (nonatomic, copy) NSString *insertedText;
- (void)insertText:(id)text;
@end

@implementation NSTextInputTestClient
- (void)insertText:(id)text { self.insertedText = text; }
@end

@interface NSTextInputTestEvent : NSObject
@property (nonatomic, copy) NSString *characters;
@end

@implementation NSTextInputTestEvent
@end

int main(void)
{
    NSTextInputTestClient *client = [[NSTextInputTestClient alloc] init];
    client.selectedRange = NSMakeRange(2, 0);
    NSTextInputContext *context =
        [NSTextInputContext inputContextWithClient:client];
    if (context.client != client ||
        !NSEqualRanges(context.selectedRange, NSMakeRange(2, 0)) ||
        context.hasMarkedText)
        return 1;
    NSTextInputTestEvent *event = [[NSTextInputTestEvent alloc] init];
    event.characters = @"x";
    if (![context acceptKeyInput:event] ||
        ![client.insertedText isEqualToString:@"x"])
        return 2;
    [context updateKeyboardInputSource];
    [context invalidateCharacterCoordinates];
    return [NSTextInputContext currentInputContext] == context ? 0 : 3;
}
