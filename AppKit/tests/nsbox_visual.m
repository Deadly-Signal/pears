// SPDX-License-Identifier: MIT
#import <AppKit/NSBox.h>
#import <AppKit/NSCell.h>

@interface NSBox (VisualProviderFixture)
- (id)_visualProvider;
@end

static BOOL ProviderHasName(NSBox *box, NSString *name)
{
    return [[[box _visualProvider] class] isEqual:NSClassFromString(name)];
}

int main(void)
{
    NSBox *box = [[NSBox alloc] initWithFrame:NSMakeRect(0.0, 0.0, 180.0, 72.0)];
    box.title = @"Visual provider heading";
    box.titlePosition = 2;
    box.borderType = 1;

    BOOL standardProvider = ProviderHasName(box, @"PearsNSBoxVisualProvider");
    NSRect standardBorder = box.borderRect;
    NSRect standardTitle = box.titleRect;

    box.boxType = NSBoxOldStyle;
    NSRect oldBorder = box.borderRect;
    NSRect oldTitle = box.titleRect;
    BOOL oldProvider = ProviderHasName(box, @"PearsNSBoxOldStyleVisualProvider");

    box.boxType = NSBoxSeparator;
    NSRect separator = box.borderRect;
    BOOL separatorProvider =
        ProviderHasName(box, @"PearsNSBoxSeparatorVisualProvider");

    box.boxType = NSBoxCustom;
    BOOL customProvider = ProviderHasName(box, @"PearsNSBoxCustomVisualProvider");
    box.borderWidth = 3.0;
    BOOL widthChangesGeometry = box.borderRect.origin.x == 3.0;
    box.borderType = 0;
    BOOL borderlessGeometry = box.borderRect.origin.x == 0.0;
    box.borderType = 1;

    NSView *content = [[NSView alloc] initWithFrame:NSZeroRect];
    box.contentViewMargins = NSMakeSize(5.0, 6.0);
    box.contentView = content;
    box.titlePosition = 0;
    NSRect titlelessContent = content.frame;
    box.titlePosition = 2;
    NSRect titledContent = content.frame;

    return standardProvider && oldProvider && separatorProvider &&
           customProvider && standardBorder.origin.x == 1.0 &&
           oldBorder.origin.x == 2.0 && oldTitle.size.height > 0.0 &&
           standardTitle.size.width > 0.0 &&
           separator.origin.y == 36.0 && separator.size.height == 1.0 &&
           widthChangesGeometry && borderlessGeometry &&
           titlelessContent.size.height > titledContent.size.height ? 0 : 1;
}
