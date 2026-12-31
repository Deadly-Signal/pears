// SPDX-License-Identifier: MIT
#import <AppKit/NSTokenAttachment.h>
#import <objc/runtime.h>

static char PearsTextAttachmentCellKey;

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

@implementation NSTextAttachment
- (instancetype)init
{
    return [super init];
}
- (NSTextAttachmentCell *)attachmentCell
{
    return objc_getAssociatedObject(self, &PearsTextAttachmentCellKey);
}
- (void)setAttachmentCell:(NSTextAttachmentCell *)cell
{
    objc_setAssociatedObject(self, &PearsTextAttachmentCellKey, cell,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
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
