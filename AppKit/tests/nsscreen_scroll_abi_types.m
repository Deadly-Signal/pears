// SPDX-License-Identifier: MIT
#import <AppKit/NSScreen.h>
#import <AppKit/NSScrollView.h>
#import <objc/runtime.h>
#import <stdio.h>
#import <string.h>

static int CheckIvar(Class cls, const char *name, const char *expectedType,
                     ptrdiff_t expectedOffset)
{
    Ivar ivar = class_getInstanceVariable(cls, name);
    if (ivar == NULL)
        return 1;
    if (ivar_getOffset(ivar) != expectedOffset ||
        strcmp(ivar_getTypeEncoding(ivar), expectedType) != 0)
        return 1;
    return 0;
}

int main(void)
{
    int failures = 0;
    failures += CheckIvar([NSScreen class], "_state", "[38^v]", 8);
    failures += CheckIvar([NSScrollView class], "_sFlags",
        "{?=\"\"b5\"findBarPosition\"b2\"predominantAxisScrolling\"b1"
        "\"hContentElasticity\"b2\"vContentElasticity\"b2\"\"b1"
        "\"findBarVisible\"b1\"autoforwardsScrollWheelEvents\"b1"
        "\"autohidesScrollers\"b1\"\"b2\"skipRemoveSuperviewCheck\"b1"
        "\"\"b1\"needsTile\"b1\"hasVerticalRuler\"b1"
        "\"hasHorizontalRuler\"b1\"showRulers\"b1\"\"b1\"borderType\"b2"
        "\"noDynamicScrolling\"b1\"hScrollerStatus\"b1\"vScrollerStatus\"b1"
        "\"hScrollerRequired\"b1\"vScrollerRequired\"b1}", 552);
    if (failures != 0)
        fprintf(stderr, "NSScreen/NSScrollView ABI type checks failed: %d\n",
                failures);
    return failures == 0 ? 0 : 1;
}
