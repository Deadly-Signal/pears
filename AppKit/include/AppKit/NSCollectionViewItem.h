// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSView.h>

@interface NSCollectionViewItem : NSObject {
@private
    NSView *_view;
    id _representedObject;
    NSInteger _highlightState;
    BOOL _selected;
}
@property (nonatomic, strong) NSView *view;
@property (nonatomic, strong) id representedObject;
@property (nonatomic, getter=isSelected) BOOL selected;
@property (nonatomic) NSInteger highlightState;
- (void)loadView;
- (void)prepareForReuse;
@end
