// SPDX-License-Identifier: MIT
// Exercise bounded in-memory image decoding and pasteboard image transfer.
#import <AppKit/NSImage.h>
#import <AppKit/NSImageView.h>
#import <AppKit/NSPasteboard.h>
#import <Foundation/NSData.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSString.h>

int main(void)
{
    NSData *png = [[NSData alloc] initWithBase64EncodedString:
        @"iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGNgYPj/HwADAgH/5ncLrgAAAABJRU5ErkJggg=="
        options:0];
    if (png == nil)
        return 1;
    NSImage *image = [[NSImage alloc] initWithData:png];
    if (image == nil || !image.isValid || image.size.width != 1.0 ||
        image.size.height != 1.0 || image.representations.count != 1)
        return 2;
    if ([[NSImage alloc] initWithData:[NSData data]] != nil ||
        [[NSImage alloc] initWithData:nil] != nil)
        return 3;

    NSPasteboard *pasteboard = [NSPasteboard pasteboardWithName:
        @"pears-nsimage-bitmap"];
    if (pasteboard == nil)
        return 4;
    [pasteboard declareTypes:@[@"NSTIFFPboardType"] owner:nil];
    if (![pasteboard setData:png forType:@"NSTIFFPboardType"])
        return 5;
    NSImage *pasted = [[NSImage alloc] initWithPasteboard:pasteboard];
    if (pasted == nil || !pasted.isValid || pasted.size.width != 1.0 ||
        pasted.size.height != 1.0)
        return 6;
    NSImageView *view = [NSImageView imageViewWithImage:nil];
    view.editable = 1;
    view.allowsCutCopyPaste = 1;
    [view paste:nil];
    if (view.image == nil || view.image.size.width != 1.0)
        return 7;
    view.templateTintColor = [NSColor blueColor];
    if (view.templateTintColor == nil)
        return 8;
    return 0;
}
