// SPDX-License-Identifier: MIT
#import <AppKit/NSResponder.h>

static unsigned int beepCount;

// NSResponder's optional platform lookup resolves to this exported hook.
void NSBeep(void)
{
    beepCount++;
}

int main(void)
{
    @autoreleasepool {
        NSResponder *responder = [NSResponder new];
        [responder noResponderFor:@selector(keyDown:)];
        if (beepCount != 1)
            return 1;

        [responder noResponderFor:@selector(keyUp:)];
        if (beepCount != 1)
            return 2;
    }
    return 0;
}
