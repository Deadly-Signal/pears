// SPDX-License-Identifier: MIT
#import <AppKit/NSTokenAttachment.h>
@implementation NSTextAttachmentCell
- (instancetype)init { return [super init]; }
- (NSSize)cellSize { return NSMakeSize(0.0, 0.0); }
- (NSSize)cellSizeForBounds:(NSRect)bounds { return bounds.size; }
- (void)drawWithFrame:(NSRect)frame inView:(id)view
{
    (void)frame;
    (void)view;
}
@end

@implementation NSTokenAttachment
- (instancetype)initWithDelegate:(id)value
{
    self = [super init];
    if (self != nil)
        self.delegate = value;
    return self;
}
- (id)delegate { return _delegate; }
- (void)setDelegate:(id)value { _delegate = value; }
- (BOOL)_needsSeparator { return _needsSeparator != 0; }
- (void)_setNeedsSeparator:(BOOL)value { _needsSeparator = value; }
@end
