// SPDX-License-Identifier: MIT
// Minimal local text-checking controller behavior.
#import <AppKit/NSTextCheckingController.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>

@interface NSTextCheckingTestClient : NSObject
@property (nonatomic, copy) NSString *string;
@property (nonatomic) NSRange selectedRange;
@property (nonatomic) NSUInteger checkCount;
@end

@implementation NSTextCheckingTestClient
- (void)checkTextInRange:(NSRange)range
                   types:(unsigned long long)types
                 options:(id)options
{
    (void)range;
    (void)types;
    (void)options;
    self.checkCount++;
}
@end

int main(void)
{
    NSTextCheckingTestClient *client = [[NSTextCheckingTestClient alloc] init];
    client.string = @"A short sentence.";
    client.selectedRange = NSMakeRange(0, 5);
    NSTextCheckingController *controller =
        [[NSTextCheckingController alloc] initWithClient:client];
    if (controller.client != client)
        return 1;
    [controller checkTextInRange:NSMakeRange(0, 5) types:1 options:nil];
    if (client.checkCount != 1)
        return 2;
    [controller _scheduleTextCheckingForRange:NSMakeRange(1, 3)];
    [controller performPendingTextChecking];
    if (client.checkCount != 2)
        return 3;
    NSRange range = NSMakeRange(0, 0);
    if ([controller menuAtIndex:0 clickedOnSelection:NO
                 effectiveRange:&range] != nil || range.location != NSNotFound)
        return 4;
    [controller invalidate];
    return controller.client == nil ? 0 : 5;
}
