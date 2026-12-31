// SPDX-License-Identifier: MIT
#import <AppKit/NSBrowserColumnViewController.h>
#import <AppKit/NSBrowserTableView.h>
#import <AppKit/NSComboBoxWindow.h>
#import <AppKit/NSNavBannerButtonCell.h>
#import <AppKit/NSNavBannerView.h>
#import <AppKit/NSNavSharedServerController.h>
#import <AppKit/NSNavSplitView.h>
#import <objc/runtime.h>
#include <assert.h>

static Ivar NSBrowserTestIvar(Class cls, const char *name)
{
    Ivar ivar = class_getInstanceVariable(cls, name);
    assert(ivar != NULL);
    return ivar;
}

int main(void)
{
    assert(ivar_getOffset(NSBrowserTestIvar([NSBrowserColumnViewController class],
                                           "_browser")) == 0x78);
    assert(ivar_getOffset(NSBrowserTestIvar([NSBrowserColumnViewController class],
                                           "_columnView")) == 0x80);
    assert(ivar_getOffset(NSBrowserTestIvar([NSBrowserColumnViewController class],
                                           "_columnIndex")) == 0x90);
    assert(ivar_getOffset(NSBrowserTestIvar([NSBrowserTableView class],
                                           "_columnController")) == 0x4e0);
    assert(ivar_getOffset(NSBrowserTestIvar([NSComboBoxWindow class],
                                           "_attachedToParent")) == 0x210);
    assert(ivar_getOffset(NSBrowserTestIvar([NSNavBannerButtonCell class],
                                           "_disabledWhenInactive")) == 0x129);
    assert(ivar_getOffset(NSBrowserTestIvar([NSNavBannerView class],
                                           "_bannerType")) == 0x220);
    assert(ivar_getOffset(NSBrowserTestIvar([NSNavSharedServerController class],
                                           "controlsStack")) == 0xc8);
    assert(class_getInstanceSize([NSNavSplitView class]) ==
           class_getInstanceSize([NSSplitView class]));
    return 0;
}
