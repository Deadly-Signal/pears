// SPDX-License-Identifier: MIT
#import <AppKit/NSApplicationExtensionItem.h>
#import <AppKit/NSApplicationExtensionSession.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSString.h>
#import <assert.h>

int main(void)
{
    NSApplicationExtensionItem *item = [[NSApplicationExtensionItem alloc] init];
    item.titleText = @"A shared item";
    item.contentText = @"Payload";
    item.attachments = @[@"file://attachment"];
    item.userInfo = @{@"source": @"test"};
    NSApplicationExtensionItem *copy = [item copy];
    assert([copy.titleText isEqualToString:@"A shared item"]);
    assert([copy.attachments count] == 1);

    NSApplicationExtensionSession *session = [[NSApplicationExtensionSession alloc] init];
    assert([session.inputItems count] == 0);
    [session completeSessionReturningItems:@[copy] error:nil];
    return 0;
}
