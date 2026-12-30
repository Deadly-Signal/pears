// SPDX-License-Identifier: MIT
#import <AppKit/NSBox.h>
#import <AppKit/NSCell.h>
#include <math.h>

@interface NSBoxFontFixture : NSObject
@property (nonatomic) double pointSize;
@property (nonatomic, copy) NSString *fontName;
@end
@implementation NSBoxFontFixture
@end

int main(void)
{
    NSBox *box = [[NSBox alloc] initWithFrame:NSMakeRect(0, 0, 120, 40)];
    box.boxType = 1;
    box.borderType = 2;
    box.titlePosition = 3;
    box.title = @"Finder";
    NSCell *titleCell = box.titleCell;
    NSBoxFontFixture *titleFont = [[NSBoxFontFixture alloc] init];
    titleFont.pointSize = 18.0;
    titleFont.fontName = @"Helvetica-Bold";
    box.titleFont = (id)titleFont;
    NSRect leftTitle = box.titleRect;
    titleCell.alignment = 2;
    NSRect centeredTitle = box.titleRect;
    titleCell.alignment = 1;
    NSRect rightTitle = box.titleRect;
    box.title = @"Replacement";
    BOOL titleCellTracksReplacement =
        [titleCell.title isEqualToString:@"Replacement"] &&
        titleCell.alignment == 0 && titleCell.font == (id)titleFont;
    box.title = @"Finder";
    [box setTitleWithMnemonic:@"Mnemonic"];
    BOOL mnemonicTitleStored = [box.title isEqualToString:@"Mnemonic"] &&
        [titleCell.title isEqualToString:@"Mnemonic"];
    box.title = @"Finder";
    titleCell.alignment = 2;
    box.borderWidth = 1.5;
    box.cornerRadius = 4.0;
    box.transparent = YES;
    box.contentViewMargins = NSMakeSize(7.0, 9.0);
    NSView *content = [[NSView alloc] initWithFrame:NSZeroRect];
    box.contentView = content;
    NSRect contentFrame = content.frame;
    box.contentViewMargins = NSMakeSize(11.0, 5.0);
    NSRect updatedContentFrame = content.frame;
    box.contentViewMargins = NSMakeSize(7.0, 9.0);
    NSRect border = box.borderRect;
    NSRect title = box.titleRect;
    box.titlePosition = 0;
    NSRect noTitle = box.titleRect;
    box.titlePosition = 3;
    box.title = @"A longer Finder section heading";
    NSRect longerTitle = box.titleRect;
    box.title = @"Finder";
    [box setFrameSize:NSMakeSize(160.0, 60.0)];
    NSRect resizedContentFrame = content.frame;
    [box setBounds:NSMakeRect(3.0, 4.0, 100.0, 50.0)];
    NSRect changedBoundsContentFrame = content.frame;
    box.titlePosition = 0;
    NSRect titlelessContentFrame = content.frame;
    box.titlePosition = 3;
    NSRect titledContentFrame = content.frame;
    box.titlePosition = 5;
    NSRect bottomTitledContentFrame = content.frame;
    box.titlePosition = 3;
    box.borderType = 0;
    NSRect borderlessContentFrame = content.frame;
    box.borderType = 2;
    box.contentViewMargins = NSMakeSize(-4.0, INFINITY);
    NSSize normalizedMargins = box.contentViewMargins;
    NSRect normalizedContentFrame = content.frame;
    box.boxType = 9;
    BOOL boxTypeUsesThreeBitStorage = box.boxType == 1;
    box.borderType = 6;
    BOOL borderTypeUsesTwoBitStorage = box.borderType == 2;
    box.boxType = NSBoxSeparator;
    box.borderType = 0;
    [box setBounds:NSMakeRect(4.0, 6.0, 80.0, 20.0)];
    NSRect separator = box.borderRect;
    box.boxType = NSBoxPrimary;
    return box.boxType == 1 && box.borderType == 2 &&
           box.titlePosition == 3 && [box.title isEqualToString:@"Finder"] &&
           box.borderWidth == 1.5 && box.cornerRadius == 4.0 &&
           box.isTransparent && border.origin.x == 1.5 &&
            box.contentView == content && content.superview == box &&
            box.contentViewMargins.width == 7.0 &&
             box.contentViewMargins.height == 9.0 &&
             contentFrame.origin.x == 7.0 && contentFrame.origin.y == 9.0 &&
             contentFrame.size.width == 106.0 && contentFrame.size.height == 22.0 &&
             updatedContentFrame.origin.x == 11.0 &&
             updatedContentFrame.origin.y == 5.0 &&
              updatedContentFrame.size.width == 98.0 &&
              updatedContentFrame.size.height == 30.0 &&
              resizedContentFrame.origin.x == 7.0 &&
              resizedContentFrame.origin.y == 9.0 &&
              resizedContentFrame.size.width == 146.0 &&
              resizedContentFrame.size.height == 42.0 &&
              changedBoundsContentFrame.origin.x == 10.0 &&
              changedBoundsContentFrame.origin.y == 13.0 &&
              changedBoundsContentFrame.size.width == 86.0 &&
              changedBoundsContentFrame.size.height == 32.0 &&
              titlelessContentFrame.size.height > titledContentFrame.size.height &&
              titledContentFrame.origin.y >= titlelessContentFrame.origin.y &&
              NSEqualRects(bottomTitledContentFrame, titlelessContentFrame) &&
              borderlessContentFrame.size.width > titledContentFrame.size.width &&
              normalizedMargins.width == 0.0 &&
              normalizedMargins.height == 0.0 &&
              normalizedContentFrame.size.width == 98.0 &&
              normalizedContentFrame.size.height == 48.0 &&
            border.origin.y == 1.5 && border.size.width == 117.0 &&
            border.size.height == 37.0 && title.size.width > 0.0 &&
            noTitle.size.width == 0.0 && noTitle.size.height == 0.0 &&
            title.size.height > 0.0 && longerTitle.size.width > title.size.width &&
            titleCell == box.titleCell && titleCell.font == (id)titleFont &&
            [titleCell.title isEqualToString:@"Finder"] &&
              titleCellTracksReplacement &&
              mnemonicTitleStored &&
             boxTypeUsesThreeBitStorage && borderTypeUsesTwoBitStorage &&
             leftTitle.origin.x < centeredTitle.origin.x &&
            centeredTitle.origin.x < rightTitle.origin.x &&
            separator.origin.x == 4.0 && separator.origin.y == 16.0 &&
            separator.size.width == 80.0 && separator.size.height == 1.0
                ? 0 : 1;
}
