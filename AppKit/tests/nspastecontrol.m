// SPDX-License-Identifier: MIT
#import <AppKit/NSPasteControl.h>

int main(void)
{
    NSPasteControl *control =
        [[NSPasteControl alloc] initWithDisplayMode:NSPasteControlDisplayModeIconOnly];
    if (control.displayMode != NSPasteControlDisplayModeIconOnly)
        return 1;
    control.displayMode = NSPasteControlDisplayModeLabelOnly;
    return control.displayMode == NSPasteControlDisplayModeLabelOnly ? 0 : 2;
}
