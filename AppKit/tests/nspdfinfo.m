// SPDX-License-Identifier: MIT
#import <AppKit/NSPDFInfo.h>
#import <assert.h>

int main(void)
{
    NSPDFInfo *info = [[NSPDFInfo alloc] init];
    info.fileExtensionHidden = YES;
    info.tagNames = @[@"archive"];
    info.paperSize = NSMakeSize(400.0, 600.0);
    assert(info.isFileExtensionHidden && [info.fileExtension isEqualToString:@"pdf"]);
    assert(info.tagNames.count == 1 && info.attributes != nil && info.panel != nil);
    NSPDFInfo *copy = [info copy];
    assert(NSEqualSizes(copy.paperSize, info.paperSize));
    return 0;
}
