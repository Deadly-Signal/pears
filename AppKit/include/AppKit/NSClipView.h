// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSView.h>

@class NSColor;
@class NSCursor;

typedef struct NSEdgeInsets {
    double top;
    double left;
    double bottom;
    double right;
} NSEdgeInsets;

// Tahoe 26.7 x86-64 storage order. NSView reserves its opaque tail so the
// first subclass field starts at the reference offset 0x218.
@interface NSClipView : NSView {
@private
    NSView *_docView;                                      // 0x218
    NSRect _docRect;                                       // 0x220
    NSPoint _scrollVelocity;                               // 0x240
    NSEdgeInsets _contentInsets;                           // 0x250
    NSSize _contentSize;                                   // 0x270
    NSColor *_backgroundColor;                             // 0x280
    NSRect _oldDocFrame;                                   // 0x288
    NSCursor *_cursor;                                     // 0x2a8
    id _scrollAnimationHelper;                             // 0x2b0
    signed char _automaticallyAdjustsContentInsets;        // 0x2b8
    struct {
        unsigned int reflectScroll:1;
        unsigned int usedByCell:1;
        unsigned int scrollClipTo:1;
        unsigned int noCopyOnScroll:1;
        unsigned int drawsBackground:1;
        unsigned int scrollInProgress:1;
        unsigned int skipRemoveSuperviewCheck:1;
        unsigned int animateCurrentScroll:1;
        unsigned int canAnimateScrolls:1;
        unsigned int nextScrollRelativeToCurrentPosition:1;
        unsigned int viewBoundsChangedOverridden:1;
        unsigned int viewFrameChangedOverridden:1;
        unsigned int documentViewAlignment:4;
        unsigned int dontConstrainScroll:1;
        unsigned int x14:4;
        unsigned int showOverlayScrollersForScrollStep:1;
        unsigned int scrollerKnobFlashSpecifier:2;
        unsigned int drawsContentShadow:1;
        unsigned int dontConstrainBoundsChange:1;
        unsigned int isScrollDueToUserAction:1;
        unsigned int automaticallyCalculateContentSize:1;
    } _cvFlags;                                            // 0x2bc
    id __scrollCompletionHandler;                          // 0x2c0
}

@property (nonatomic, retain) NSView *documentView;
@property (nonatomic, readonly) NSRect documentRect;
@property (nonatomic, readonly) NSRect documentVisibleRect;
@property (nonatomic) NSEdgeInsets contentInsets;
@property (nonatomic) NSSize contentSize;
@property (nonatomic) signed char automaticallyAdjustsContentInsets;
@property (nonatomic) signed char automaticallyCalculatesContentSize;
@property (nonatomic, copy) NSColor *backgroundColor;
@property (nonatomic) signed char drawsBackground;
@property (nonatomic) signed char copiesOnScroll;
@property (nonatomic, retain) NSCursor *documentCursor;
- (void)scrollToPoint:(NSPoint)point;
- (void)setBoundsOrigin:(NSPoint)origin;
- (NSRect)bounds;
@end
