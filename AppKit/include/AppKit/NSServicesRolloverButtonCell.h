// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSButtonCell.h>

@interface NSServicesRolloverButtonCell : NSButtonCell {
@private
    long long _style;
}
+ (instancetype)serviceRolloverButtonCellForStyle:(long long)style;
- (instancetype)initWithStyle:(long long)style;
@property (nonatomic, readonly) long long style;
- (NSRect)rectForBounds:(NSRect)bounds preferredEdge:(NSUInteger)edge;
- (signed char)trackMouse:(id)event inRect:(NSRect)rect ofView:(id)view
             untilMouseUp:(signed char)untilMouseUp;
@end
