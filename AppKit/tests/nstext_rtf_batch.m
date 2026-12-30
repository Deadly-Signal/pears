// SPDX-License-Identifier: MIT
// Focused checks for NSText document import/export boundary behavior.
#import <AppKit/NSText.h>
#import <Foundation/NSData.h>

int main(void)
{
    NSText *text = [[NSText alloc] initWithFrame:NSMakeRect(0.0, 0.0, 240.0, 80.0)];
    text.editable = YES;
    text.string = @"first second";
    [text replaceCharactersInRange:NSMakeRange(6, 6) withRTF:nil];
    [text replaceCharactersInRange:NSMakeRange(NSUIntegerMax, 0)
                            withRTFD:[NSData data]];
    if (![text.string isEqualToString:@"first second"])
        return 1;
    if ([text RTFFromRange:NSMakeRange(NSUIntegerMax, 0)] != nil ||
        [text RTFDFromRange:NSMakeRange(0, NSUIntegerMax)] != nil)
        return 2;
    if ([text readRTFDFromFile:nil] ||
        [text writeRTFDToFile:nil atomically:YES])
        return 3;
    [text scrollRangeToVisible:NSMakeRange(7, NSUIntegerMax)];
    [text scrollRangeToVisible:NSMakeRange(NSUIntegerMax, 1)];
    return [text.string isEqualToString:@"first second"] ? 0 : 4;
}
