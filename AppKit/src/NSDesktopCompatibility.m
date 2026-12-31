// SPDX-License-Identifier: MIT
#import <AppKit/NSGraphics.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSScreen.h>
#import <AppKit/NSSound.h>
#import <Foundation/NSObject.h>
#include <dlfcn.h>
#include <math.h>
#include <stdint.h>
#include <unistd.h>

// AudioServicesPlayAlertSound(kSystemSoundID_UserPreferredAlert) is the
// behavior Tahoe's NSBeep uses. Resolve it lazily so the framework still links
// on hosts without AudioToolbox, and fall back to NSSound or a terminal bell.
static void (*PearsAlertSoundFunction)(uint32_t);
static BOOL PearsAlertSoundLookedUp;

void NSBeep(void)
{
    @synchronized ([NSObject class]) {
        if (!PearsAlertSoundLookedUp) {
            PearsAlertSoundLookedUp = YES;
            void *audioToolbox = dlopen(
                "/System/Library/Frameworks/AudioToolbox.framework/Versions/A/AudioToolbox",
                RTLD_LAZY);
            if (audioToolbox != NULL) {
                PearsAlertSoundFunction =
                    (void (*)(uint32_t))dlsym(audioToolbox,
                                              "AudioServicesPlayAlertSound");
            }
        }
    }
    if (PearsAlertSoundFunction != NULL) {
        PearsAlertSoundFunction(0x1000u);
        return;
    }
    NSSound *sound = [NSSound soundNamed:@"Beep"];
    if (sound != nil && [sound play])
        return;
    if (isatty(STDERR_FILENO))
        (void)write(STDERR_FILENO, "\a", 1);
}

// pearOS desktop compatibility entry points used by TopBar and the sibling
// open desktop applications. They are thin adapters over repository-owned
// NSWindow and NSScreen behavior, not a separate window backend.
FOUNDATION_EXPORT void OpenWindowDisplay(NSWindow *window);
FOUNDATION_EXPORT BOOL OpenWindowIsOrdered(NSWindow *window);
FOUNDATION_EXPORT CGFloat OpenScreenWidth(void);
FOUNDATION_EXPORT CGFloat OpenScreenHeight(void);

void OpenWindowDisplay(NSWindow *window)
{
    if (window != nil)
        [window display];
}

BOOL OpenWindowIsOrdered(NSWindow *window)
{
    return window != nil && [window isVisible];
}

CGFloat OpenScreenWidth(void)
{
    NSScreen *screen = [NSScreen mainScreen];
    NSRect frame = screen != nil ? screen.frame : NSZeroRect;
    return (isfinite(frame.size.width) && frame.size.width > 0.0)
        ? frame.size.width : 1280.0;
}

CGFloat OpenScreenHeight(void)
{
    NSScreen *screen = [NSScreen mainScreen];
    NSRect frame = screen != nil ? screen.frame : NSZeroRect;
    return (isfinite(frame.size.height) && frame.size.height > 0.0)
        ? frame.size.height : 800.0;
}
