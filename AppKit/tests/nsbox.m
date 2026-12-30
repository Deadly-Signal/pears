// SPDX-License-Identifier: MIT
#import <AppKit/NSBox.h>
#import <AppKit/NSCell.h>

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
    box.borderWidth = 1.5;
    box.cornerRadius = 4.0;
    box.transparent = YES;
    box.contentViewMargins = NSMakeSize(7.0, 9.0);
    NSView *content = [[NSView alloc] initWithFrame:NSZeroRect];
    box.contentView = content;
    NSRect border = box.borderRect;
    NSRect title = box.titleRect;
    box.titlePosition = 0;
    NSRect noTitle = box.titleRect;
    box.titlePosition = 3;
    box.title = @"A longer Finder section heading";
    NSRect longerTitle = box.titleRect;
    box.title = @"Finder";
    return box.boxType == 1 && box.borderType == 2 &&
           box.titlePosition == 3 && [box.title isEqualToString:@"Finder"] &&
           box.borderWidth == 1.5 && box.cornerRadius == 4.0 &&
           box.isTransparent && border.origin.x == 1.5 &&
            box.contentView == content && content.superview == box &&
            box.contentViewMargins.width == 7.0 &&
            box.contentViewMargins.height == 9.0 &&
            border.origin.y == 1.5 && border.size.width == 117.0 &&
            border.size.height == 37.0 && title.size.width > 0.0 &&
            noTitle.size.width == 0.0 && noTitle.size.height == 0.0 &&
           title.size.height > 0.0 && longerTitle.size.width > title.size.width &&
           titleCell == box.titleCell && titleCell.font == (id)titleFont &&
           [titleCell.title isEqualToString:@"Finder"] &&
           leftTitle.origin.x < centeredTitle.origin.x &&
           centeredTitle.origin.x < rightTitle.origin.x ? 0 : 1;
}
