// SPDX-License-Identifier: MIT
#import <AppKit/NSPrintInfo.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSValue.h>
#import <assert.h>

int main(void)
{
    NSPrintInfo *info = [[NSPrintInfo alloc] initWithDictionary:
                         @{@"NSPaperName": @"A4",
                           @"NSPrintOrientation": @(NSLandscapeOrientation),
                           @"NSPrintScalingFactor": @1.25,
                           @"NSPrintLeftMargin": @18.0}];
    assert(info.orientation == NSLandscapeOrientation);
    assert(info.scalingFactor == 1.25);
    assert(info.leftMargin == 18.0);
    assert(info.rightMargin == 72.0);
    assert(info.topMargin == 72.0);
    assert(info.bottomMargin == 72.0);
    assert([info.paperName isEqualToString:@"A4"]);
    assert(NSEqualSizes(info.paperSize, [NSPrintInfo sizeForPaperName:@"A4"]));
    assert([info.printSettings objectForKey:@"NSPrintScalingFactor"] != nil);
    [info updateFromPMPageFormat];
    [info updateFromPMPrintSettings];
    assert(info.orientation == NSLandscapeOrientation);
    assert(info.scalingFactor == 1.25);

    NSMutableDictionary *liveSettings = info.printSettings;
    [liveSettings setObject:@2.5 forKey:@"NSPrintScalingFactor"];
    [info updateFromPMPrintSettings];
    assert(info.scalingFactor == 2.5);

    NSDictionary *snapshot = info.dictionary;
    NSPrintInfo *roundTrip = [[NSPrintInfo alloc] initWithDictionary:snapshot];
    assert(roundTrip.orientation == NSLandscapeOrientation);
    assert(roundTrip.scalingFactor == 1.25);
    assert(roundTrip.leftMargin == 18.0);
    roundTrip.paperSize = NSMakeSize(700.0, 900.0);
    assert(NSEqualSizes(roundTrip.paperSize, NSMakeSize(700.0, 900.0)));
    assert(!NSEqualSizes(info.paperSize, roundTrip.paperSize));
    [roundTrip updateFromPMPageFormat];
    assert(NSEqualSizes(roundTrip.paperSize, NSMakeSize(700.0, 900.0)));

    NSPrintInfo *invalid = [[NSPrintInfo alloc] initWithDictionary:
                            @{@"NSPaperSize": [NSValue valueWithSize:NSZeroSize],
                              @"NSPrintScalingFactor": @(-2.0),
                              @"NSPrintBottomMargin": @(-1.0)}];
    assert(NSEqualSizes(invalid.paperSize, NSMakeSize(612.0, 792.0)));
    assert(invalid.scalingFactor == 1.0);
    assert(invalid.bottomMargin == 72.0);
    invalid.orientation = (NSPrintingOrientation)99;
    assert(invalid.orientation == NSPortraitOrientation);
    invalid.paperName = @"A3";
    assert(NSEqualSizes(invalid.paperSize, [NSPrintInfo sizeForPaperName:@"A3"]));
    assert([[NSPrintInfo allowedAttributeClasses] count] > 0);
    [invalid setUpPrintOperationDefaultValues];
    assert(invalid.jobDisposition != nil);
    [invalid setDictionary:@{@"NSPaperName": @"Legal",
                             @"NSPrintScalingFactor": @2.0,
                             @"NSPrintTopMargin": @12.0}];
    assert([invalid.paperName isEqualToString:@"Legal"]);
    assert(NSEqualSizes(invalid.paperSize,
                        [NSPrintInfo sizeForPaperName:@"Legal"]));
    assert(invalid.scalingFactor == 2.0 && invalid.topMargin == 12.0);
    assert(invalid.leftMargin == 72.0 && invalid.orientation == NSPortraitOrientation);
    return 0;
}
