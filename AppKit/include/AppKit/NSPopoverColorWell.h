// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSColorWell.h>
#import <AppKit/NSPopover.h>

@interface NSPopoverColorWell : NSColorWell <NSPopoverDelegate> {
@private
    struct {
        unsigned int _noSelection : 1;
        unsigned int _emptyEnabled : 1;
    } _flags;
}
@property (nonatomic) signed char hasNoSelection;
@property (nonatomic, copy) id afterRenderer;
@property (nonatomic, getter=isEmptyColorEnabled) signed char emptyColorEnabled;
+ (NSColor *)emptyColor;
+ (NSColor *)nullColor;
+ (void)drawEmptyColorSwatchInRect:(NSRect)rect enabled:(signed char)enabled;
- (void)setColor:(NSColor *)color;
- (void)performClick:(id)sender;
- (void)mouseDown:(id)event;
@end
