// SPDX-License-Identifier: MIT
#import <AppKit/NSPrintInfo.h>
#import <AppKit/NSGraphics.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSNull.h>
#import <Foundation/NSValue.h>
#import <assert.h>
#include <math.h>

int main(void)
{
    NSPrintInfo *info = [[NSPrintInfo alloc] init];
    assert(info.horizontalPagination == NSFitPagination);
    assert(info.verticalPagination == NSAutoPagination);
    info.horizontalPagination = NSClipPagination;
    info.verticalPagination = NSFitPagination;
    assert(info.horizontalPagination == NSClipPagination);
    assert(info.verticalPagination == NSFitPagination);
    info.horizontalPagination = 99;
    assert(info.horizontalPagination == NSFitPagination);
    NSPrintInfo *invalidPagination = [[NSPrintInfo alloc] initWithDictionary:
        @{@"NSPrintHorizontalPagination": @(-1),
          @"NSPrintVerticalPagination": @"invalid"}];
    assert(invalidPagination.horizontalPagination == NSFitPagination);
    assert(invalidPagination.verticalPagination == NSAutoPagination);

    info.paperSize = NSMakeSize(600.0, 800.0);
    info.leftMargin = 10.0;
    info.rightMargin = 20.0;
    info.topMargin = 30.0;
    info.bottomMargin = 40.0;
    info.leftMargin = -1.0;
    info.rightMargin = NAN;
    info.topMargin = INFINITY;
    assert(info.leftMargin == 10.0 && info.rightMargin == 20.0);
    assert(info.topMargin == 30.0 && info.bottomMargin == 40.0);
    NSRect bounds = info.imageablePageBounds;
    assert(bounds.origin.x == 10.0 && bounds.origin.y == 40.0);
    assert(bounds.size.width == 570.0 && bounds.size.height == 730.0);
    assert(NSEqualRects([info rectForPage], NSMakeRect(0.0, 0.0, 600.0, 800.0)));

    info.orientation = NSLandscapeOrientation;
    assert(NSEqualRects([info rectForPage], NSMakeRect(0.0, 0.0, 800.0, 600.0)));
    bounds = info.imageablePageBounds;
    assert(bounds.origin.x == 40.0 && bounds.origin.y == 20.0);
    assert(bounds.size.width == 730.0 && bounds.size.height == 570.0);

    info.orientation = NSPortraitOrientation;
    info.scalingFactor = 2.0;
    bounds = info.imageablePageBounds;
    assert(bounds.origin.x == 20.0 && bounds.origin.y == 80.0);
    assert(bounds.size.width == 1140.0 && bounds.size.height == 1460.0);

    info.scalingFactor = 1.0;
    info.leftMargin = 400.0;
    bounds = info.imageablePageBounds;
    assert(bounds.size.width == 0.0 && bounds.size.height == 730.0);

    NSPrintInfo *copy = [info copy];
    copy.leftMargin = 50.0;
    assert(info.leftMargin == 10.0 && copy.leftMargin == 50.0);
    assert(NSEqualSizes([NSPrintInfo sizeForPaperName:@"Letter"], NSMakeSize(612.0, 792.0)));
    assert([NSPrintInfo sizeForPaperName:@"unknown"].width == 0.0);
    NSPrintInfo *named = [[NSPrintInfo alloc] initWithDictionary:
                          @{ @"NSPaperName": @"A4", @"NSPrintOrientation": @7,
                             @"NSPrintScalingFactor": @0.0 }];
    assert(NSEqualSizes(named.paperSize, [NSPrintInfo sizeForPaperName:@"A4"]));
    assert(named.orientation == NSPortraitOrientation && named.scalingFactor == 1.0);
    NSPrintInfo *paperDefault = [[NSPrintInfo alloc] initWithDictionary:
                                 @{@"NSPaperName": @"A4"}];
    assert(NSEqualSizes(paperDefault.paperSize,
                        [NSPrintInfo sizeForPaperName:@"A4"]));
    named.paperName = @"Letter";
    assert(NSEqualSizes(named.paperSize, NSMakeSize(612.0, 792.0)));
    named.paperSize = NSMakeSize(700.0, 900.0);
    named.scalingFactor = 1.5;
    NSDictionary *roundTrip = named.dictionary;
    NSPrintInfo *restored = [[NSPrintInfo alloc] initWithDictionary:roundTrip];
    assert(NSEqualSizes(restored.paperSize, NSMakeSize(700.0, 900.0)));
    assert(restored.scalingFactor == 1.5);
    restored.scalingFactor = -1.0;
    assert(restored.scalingFactor == 1.5);
    restored.scalingFactor = INFINITY;
    assert(restored.scalingFactor == 1.5);

    NSPrintInfo *hostile = [[NSPrintInfo alloc] initWithDictionary:
                            @{ @"NSPaperSize": [NSValue valueWithSize:
                                  NSMakeSize(INFINITY, 800.0)],
                               @"NSPrintLeftMargin": @(-12.0),
                               @"NSPrintRightMargin": @(INFINITY),
                               @"NSPrintTopMargin": @20.0,
                               @"NSPrintBottomMargin": @20.0 }];
    assert(NSEqualSizes(hostile.paperSize, NSMakeSize(612.0, 792.0)));
    bounds = hostile.imageablePageBounds;
    assert(bounds.origin.x == 0.0 && bounds.origin.y == 20.0);
    assert(bounds.size.width == 612.0 && bounds.size.height == 752.0);
    assert(hostile.leftMargin == 72.0 && hostile.rightMargin == 72.0);
    hostile.bottomMargin = -INFINITY;
    hostile.topMargin = -2.0;
    assert(hostile.bottomMargin == 20.0 && hostile.topMargin == 20.0);

    info.jobDisposition = @"NSPrintSaveJob";
    assert([info.jobDisposition isEqualToString:@"NSPrintSaveJob"]);
    info.jobDisposition = @"customDisposition";
    assert([info.jobDisposition isEqualToString:@"customDisposition"]);
    info.jobDisposition = nil;
    assert(info.jobDisposition == nil);
    NSMutableDictionary *attributes = [NSMutableDictionary dictionary];
    [attributes setObject:@42 forKey:@"NSPrintJobDisposition"];
    NSPrintInfo *invalidDisposition = [[NSPrintInfo alloc] initWithDictionary:attributes];
    assert(invalidDisposition.jobDisposition == nil);

    NSPrintInfo *normalized = [[NSPrintInfo alloc] initWithDictionary:
        @{ @"NSPaperName": [NSNull null],
           @"NSPaperSize": [NSValue valueWithSize:NSMakeSize(NAN, 0.0)],
           @"NSPrintOrientation": @"sideways",
           @"NSPrintScalingFactor": @"invalid",
           @"NSPrintLeftMargin": @(-1.0),
           @"NSPrintJobDisposition": [NSNull null] }];
    assert([normalized.paperName isEqualToString:@"Letter"]);
    assert(NSEqualSizes(normalized.paperSize, NSMakeSize(612.0, 792.0)));
    assert(normalized.orientation == NSPortraitOrientation);
    assert(normalized.scalingFactor == 1.0);
    assert(normalized.leftMargin == 72.0);
    assert(normalized.jobDisposition == nil);

    [normalized setDictionary:@{
        @"NSPaperName": @"A4",
        @"NSPaperSize": [NSValue valueWithSize:NSMakeSize(700.0, 900.0)],
        @"NSPrintOrientation": @(NSLandscapeOrientation),
        @"NSPrintScalingFactor": @1.25,
        @"NSPrintTopMargin": @24.0,
        @"NSPrintJobDisposition": @"NSPrintSaveJob",
        @"unsafe": [NSNull null]
    }];
    NSDictionary *normalizedSnapshot = normalized.dictionary;
    assert([normalized.paperName isEqualToString:@"A4"]);
    assert(NSEqualSizes(normalized.paperSize, NSMakeSize(700.0, 900.0)));
    assert(normalized.orientation == NSLandscapeOrientation);
    assert(normalized.scalingFactor == 1.25);
    assert(normalized.topMargin == 24.0);
    assert(normalized.jobDisposition != nil);
    assert([normalizedSnapshot objectForKey:@"unsafe"] == nil);
    NSPrintInfo *normalizedCopy = [[NSPrintInfo alloc] initWithDictionary:normalizedSnapshot];
    assert([normalizedCopy.dictionary isEqualToDictionary:normalizedSnapshot]);
    return 0;
}
