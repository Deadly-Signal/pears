// SPDX-License-Identifier: MIT
#import <AppKit/NSTextEncapsulation.h>
#import <AppKit/NSTextToken.h>
#import <AppKit/NSTextTokensController.h>
#import <AppKit/NSAutoFillTextSuggestion.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSString.h>

int main(void)
{
    NSTextEncapsulation *encapsulation = [[NSTextEncapsulation alloc]
        initWithStyle:2 scale:1.5 strength:0.75 color:nil plainText:@"sample"];
    if (encapsulation.style != 2 || encapsulation.scale != 1.5 ||
        encapsulation.strength != 0.75 || ![encapsulation.plainText isEqual:@"sample"])
        return 1;

    NSTextToken *token = [[NSTextToken alloc] initWithRepresentedObject:@"value" title:@"label"];
    NSTextTokensController *controller = [[NSTextTokensController alloc] init];
    controller.untokenizedText = @"pending";
    [controller replaceUntokenizedTextWithToken:token];
    if (controller.tokens.count != 1 || controller.untokenizedText.length != 0)
        return 2;

    NSAutoFillTextSuggestion *suggestion =
        [[NSAutoFillTextSuggestion alloc] initWithContents:@{@"string": @"fill"}];
    if (![suggestion.inputTextRepresentation isEqual:@"fill"] || !suggestion.isValid)
        return 3;
    return 0;
}
