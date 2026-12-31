// SPDX-License-Identifier: MIT
#import <AppKit/NSSecureTextView.h>
#import <AppKit/NSConcretePrintOperation.h>
#import <AppKit/NSFontPanelColorWellVisualProvider.h>
#import <AppKit/NSObservableDefaults.h>
#import <AppKit/NSCloudSharingParticipantDetails.h>
#import <AppKit/NSSolarium.h>
#import <AppKit/NSSplitViewSplitter.h>
#import <AppKit/NSTabViewControllerSegmentedControlUIProvider.h>
#import <AppKit/NSUIHeartBeat.h>
#import <AppKit/NSWindowSharingSessionHostButton.h>

int main(void)
{
    if (NSClassFromString(@"NSOSPDefaults") == Nil) return 1;
    if (NSClassFromString(@"NSSecureTextView") == Nil) return 2;
    if (NSClassFromString(@"NSConcretePrintOperation") == Nil) return 3;
    if (NSClassFromString(@"_NSSolarium") == Nil) return 4;
    return 0;
}
