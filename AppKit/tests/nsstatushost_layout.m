// SPDX-License-Identifier: MIT
#import <AppKit/NSStatusItemHost.h>
#import <AppKit/NSStatusItemHostListener.h>
#import <AppKit/NSStatusItemHostingView.h>
#import <AppKit/NSStatusItemAuxiliaryHostingView.h>
#import <AppKit/NSLocalStatusItem.h>
#import <AppKit/NSBannerView.h>
#import <AppKit/NSOcclusionDetectionView.h>
#import <AppKit/NSPrivacyIndicatorView.h>
#import <AppKit/NSScreenBackgroundView.h>
#import <AppKit/NSLumaReadingView.h>
#import <objc/runtime.h>
#include <assert.h>

int main(void)
{
    assert(class_getInstanceSize([NSStatusItemHost class]) == 0x80);
    assert(class_getInstanceSize([NSStatusItemHostingView class]) == 0x260);
    assert(class_getInstanceSize([NSStatusItemAuxiliaryHostingView class]) == 0x230);
    assert(class_getInstanceSize([NSStatusItemHostListener class]) == 0x20);
    assert(class_getInstanceSize([NSLocalStatusItem class]) == 0xf0);
    assert(class_getInstanceSize([NSBannerView class]) == 0x250);
    assert(class_getInstanceSize([NSOcclusionDetectionView class]) == 0x270);
    assert(class_getInstanceSize([NSPrivacyIndicatorView class]) == 0x238);
    assert(class_getInstanceSize([NSScreenBackgroundView class]) == class_getInstanceSize([NSView class]));
    assert(class_getInstanceSize([NSLumaReadingView class]) == 0x220);
    return 0;
}
