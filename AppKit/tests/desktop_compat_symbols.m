// SPDX-License-Identifier: MIT
// Cross-link the desktop compatibility symbols used by pearOS apps.
#import <AppKit/NSAccessibility.h>
#import <AppKit/NSDesktopConstants.h>
#import <AppKit/NSGraphics.h>
#import <AppKit/NSImage.h>
#import <AppKit/NSView.h>
#import <AppKit/NSWindow.h>

FOUNDATION_EXPORT void OpenWindowDisplay(NSWindow *window);
FOUNDATION_EXPORT BOOL OpenWindowIsOrdered(NSWindow *window);
FOUNDATION_EXPORT CGFloat OpenScreenWidth(void);
FOUNDATION_EXPORT CGFloat OpenScreenHeight(void);

int main(void)
{
    if (NSFontWeightUltraLight != -0.8 ||
        NSFontWeightThin != -0.6 ||
        NSFontWeightLight != -0.4 ||
        NSFontWeightBold != 0.4 ||
        NSFontWeightHeavy != 0.56 ||
        NSFontWeightBlack != 0.62 ||
        ![NSFontWeightTrait isEqualToString:@"NSCTFontWeightTrait"])
        return 1;
    if (![NSPasteboardTypeString isEqualToString:@"public.utf8-plain-text"] ||
        ![NSPasteboardTypeRTF isEqualToString:@"public.rtf"] ||
        ![NSPasteboardTypeRTFD isEqualToString:@"com.apple.flat-rtfd"] ||
        ![NSPasteboardTypePNG isEqualToString:@"public.png"] ||
        ![NSPasteboardTypeHTML isEqualToString:@"public.html"])
        return 2;
    if (![NSOptionsKey isEqualToString:@"NSOptions"] ||
        ![NSObservedObjectKey isEqualToString:@"NSObservedObject"] ||
        ![NSObservedKeyPathKey isEqualToString:@"NSObservedKeyPath"] ||
        ![NSImageNameApplicationIcon isEqualToString:@"NSApplicationIcon"] ||
        ![NSImageNameCaution isEqualToString:@"NSCaution"] ||
        ![NSImageNameNetwork isEqualToString:@"NSNetwork"])
        return 3;
    if (![NSCollectionElementKindSectionHeader
            isEqualToString:@"NSCollectionElementKindSectionHeader"] ||
        ![NSCollectionElementKindSectionFooter
            isEqualToString:@"NSCollectionElementKindSectionFooter"])
        return 4;
    if (![NSAccessibilitySystemDialogSubrole
            isEqualToString:@"AXSystemDialog"])
        return 5;

    NSView *view = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 10, 10)];
    view.postsFrameChangedNotifications = YES;
    view.postsBoundsChangedNotifications = YES;
    if (!view.postsFrameChangedNotifications ||
        !view.postsBoundsChangedNotifications)
        return 6;
    [view setFrame:NSMakeRect(0, 0, 20, 20)];
    [view setBounds:NSMakeRect(1, 1, 20, 20)];

    NSUpdateDynamicServices();
    NSBeep();
    if (OpenWindowIsOrdered(nil))
        return 7;
    OpenWindowDisplay(nil);
    if (!(OpenScreenWidth() > 0.0) || !(OpenScreenHeight() > 0.0))
        return 8;
    return 0;
}
