// SPDX-License-Identifier: MIT
#import <AppKit/NSScrollView.h>
#import <objc/runtime.h>

static char PearsScrollViewDocumentViewKey;

@implementation NSScrollView

- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    if (self) {
        _contentView = nil;
    }
    return self;
}

- (NSClipView *)contentView { return _contentView; }
- (void)setContentView:(NSClipView *)contentView { _contentView = contentView; }
- (NSView *)documentView
{
    return objc_getAssociatedObject(self, &PearsScrollViewDocumentViewKey);
}
- (void)setDocumentView:(NSView *)documentView
{
    objc_setAssociatedObject(self, &PearsScrollViewDocumentViewKey, documentView,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (BOOL)hasVerticalScroller { return _sFlags.vScrollerRequired; }
- (void)setHasVerticalScroller:(BOOL)flag { _sFlags.vScrollerRequired = flag != NO; }
- (BOOL)hasHorizontalScroller { return _sFlags.hScrollerRequired; }
- (void)setHasHorizontalScroller:(BOOL)flag { _sFlags.hScrollerRequired = flag != NO; }
- (BOOL)autohidesScrollers { return _sFlags.autohidesScrollers; }
- (void)setAutohidesScrollers:(BOOL)flag { _sFlags.autohidesScrollers = flag != NO; }
- (NSBorderType)borderType { return (NSBorderType)_sFlags.borderType; }
- (void)setBorderType:(NSBorderType)borderType
{
    if (borderType <= NSGrooveBorder)
        _sFlags.borderType = (unsigned int)borderType;
}

// No clip-view implementation exists yet. These report the document's own
// bounds and deliberately do not pretend to move or resize a subview.
- (NSRect)documentVisibleRect
{
    NSView *document = self.documentView;
    return document ? document.bounds : NSMakeRect(0, 0, 0, 0);
}

- (void)scrollClipView:(NSClipView *)clipView toPoint:(NSPoint)point
{
    (void)clipView;
    (void)point;
}

@end
