// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSGeometry.h>

@class NSPopover;
@class NSView;

@interface NSPopoverAnimationController : NSObject {
@private
    NSPopover *_popover;
    unsigned long long _preferredEdge;
    __weak NSView *_anchorView;
    NSRect _positioningRect;
    id _reserved2;
    unsigned int _reservedPopoverFlags;
}
+ (instancetype)popoverAnimationControllerWithPopover:(NSPopover *)popover;
@property (nonatomic, readonly) NSPopover *popover;
@property (nonatomic) unsigned long long preferredEdge;
@property (nonatomic, weak) NSView *anchorView;
@property (nonatomic) NSRect positioningRect;
- (void)recognizerWillBeginAnimation:(id)animation;
- (void)recognizerDidUpdateAnimation:(id)animation;
- (void)recognizerDidCompleteAnimation:(id)animation;
- (void)recognizerDidDismissAnimation:(id)animation;
- (void)recognizerDidCancelAnimation:(id)animation;
@end
