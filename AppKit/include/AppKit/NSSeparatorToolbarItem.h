// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSToolbar.h>

@interface NSTrackingSeparatorToolbarItem : NSToolbarItem
{
@private
    NSView *_separatorView;
    struct {
        unsigned int isAlignmentSatisfied:1;
        unsigned int alignmentIsAlwaysSatisfied:1;
        unsigned int fullHeightDividersDisabled:1;
        unsigned int alignmentNeedsUpdate:1;
        unsigned int alignmentRequired:1;
        unsigned int inPalette:1;
        unsigned int reserved:26;
    } _flags;
    signed char representsSidebar;
    signed char representsTrailingSidebar;
}
@property (nonatomic, readonly) CGFloat dividerWidth;
@property (nonatomic) long long dividerIndex;
@property (nonatomic, retain) id splitView;
@end

@interface NSSeparatorToolbarItem : NSTrackingSeparatorToolbarItem
+ (instancetype)separatorToolbarItemWithIdentifier:(NSString *)identifier
                                trackingSplitView:(id)view
                                      dividerIndex:(long long)index;
@property (nonatomic, readonly) CGFloat separatorThickness;
- (void)drawRect:(NSRect)rect;
@end
