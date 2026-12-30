// SPDX-License-Identifier: MIT
// Exercise NSSavePanel content-type and final filename extension policy.
#import <AppKit/NSSavePanel.h>
#import <Foundation/NSURL.h>

@interface TestSaveContentType : NSObject
@property (nonatomic, copy) NSString *preferredFilenameExtension;
@end

@implementation TestSaveContentType
@end

int main(void)
{
    TestSaveContentType *text = [[TestSaveContentType alloc] init];
    text.preferredFilenameExtension = @"txt";
    TestSaveContentType *pdf = [[TestSaveContentType alloc] init];
    pdf.preferredFilenameExtension = @"pdf";

    NSSavePanel *panel = [NSSavePanel savePanel];
    panel.allowedContentTypes = @[text, pdf];
    if (panel.currentContentType != text ||
        ![panel.currentExtension isEqualToString:@"txt"])
        return 1;

    panel.nameFieldStringValue = @"notes.PDF";
    if (panel.currentContentType != pdf ||
        ![panel.nameFieldStringValue isEqualToString:@"notes.PDF"])
        return 2;

    panel.finalURL = [NSURL fileURLWithPath:@"/tmp/report"];
    if (![panel.finalURL.lastPathComponent isEqualToString:@"report.pdf"] ||
        ![panel.URL.pathExtension isEqualToString:@"pdf"])
        return 3;

    panel.allowsOtherFileTypes = YES;
    panel.finalURL = [NSURL fileURLWithPath:@"/tmp/archive.zip"];
    if (![panel.finalURL.lastPathComponent isEqualToString:@"archive.zip"])
        return 4;

    panel.allowsOtherFileTypes = NO;
    panel.currentContentType = text;
    panel.finalURL = [NSURL fileURLWithPath:@"/tmp/report.zip"];
    if (![panel.finalURL.lastPathComponent isEqualToString:@"report.txt"])
        return 5;
    return 0;
}
