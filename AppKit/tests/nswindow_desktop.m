// SPDX-License-Identifier: MIT
// Exercise NSWindow desktop state and frame constraints without a guest.
#import <AppKit/NSWindow.h>
#import <Foundation/NSString.h>
#import <objc/runtime.h>
#include <math.h>

@interface DesktopFixtureWindow : NSWindow
@property NSRect fixtureFrame;
@property NSUInteger frameUpdates;
@end

@implementation DesktopFixtureWindow
- (NSRect)frame { return self.fixtureFrame; }
- (void)setFrame:(NSRect)frame display:(BOOL)display
{
    (void)display;
    self.fixtureFrame = frame;
    self.frameUpdates++;
}
@end

int main(void)
{
    DesktopFixtureWindow *window = [[DesktopFixtureWindow alloc] init];
    window.fixtureFrame = NSMakeRect(20.0, 30.0, 400.0, 300.0);
    window.minSize = NSMakeSize(200.0, 120.0);
    window.maxSize = NSMakeSize(800.0, 600.0);
    [window setFrame:NSMakeRect(0.0, 0.0, 100.0, 900.0) display:NO];
    BOOL clampsIndependentDimensions =
        fabs(window.frame.size.width - 200.0) < 0.01 &&
        fabs(window.frame.size.height - 600.0) < 0.01;

    window.aspectRatio = NSMakeSize(16.0, 9.0);
    [window setFrame:NSMakeRect(0.0, 0.0, 500.0, 400.0) display:NO];
    BOOL appliesContentAspectRatio =
        fabs(window.frame.size.width / window.frame.size.height - 16.0 / 9.0) < 0.01;
    NSSize previousRatio = window.aspectRatio;
    window.aspectRatio = NSMakeSize(0.0, 9.0);
    BOOL rejectsInvalidAspectRatio =
        window.aspectRatio.width == previousRatio.width &&
        window.aspectRatio.height == previousRatio.height;

    window.representedFilename = @"/Users/example/report.txt";
    window.documentEdited = YES;
    BOOL documentChromePropertiesRoundTrip =
        [window.representedFilename isEqualToString:@"/Users/example/report.txt"] &&
        window.isDocumentEdited;
    window.documentEdited = NO;
    BOOL editedFlagClears = !window.isDocumentEdited;

    window.level = 7;
    BOOL storesWindowLevel = window.level == 7;
    BOOL pointConversionRoundTrips = YES;
    NSPoint source = NSMakePoint(12.0, 34.0);
    NSPoint screen = [window convertPointToScreen:source];
    NSPoint local = [window convertPointFromScreen:screen];
    pointConversionRoundTrips = fabs(local.x - source.x) < 0.01 &&
        fabs(local.y - source.y) < 0.01;

    return clampsIndependentDimensions && appliesContentAspectRatio &&
        rejectsInvalidAspectRatio && documentChromePropertiesRoundTrip &&
        editedFlagClears && storesWindowLevel && pointConversionRoundTrips ? 0 : 1;
}
