// SPDX-License-Identifier: MIT
#import <AppKit/NSPreviewRepresentingActivityItem.h>
#import <objc/runtime.h>

static char PearsPreviewImageKey, PearsPreviewIconKey;

@implementation NSPreviewRepresentingActivityItem
- (instancetype)initWithItem:(id)item title:(NSString *)title image:(id)image icon:(id)icon
{
    self = [self initWithItem:item title:title imageProvider:nil iconProvider:nil];
    if (self != nil) {
        objc_setAssociatedObject(self, &PearsPreviewImageKey, image, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(self, &PearsPreviewIconKey, icon, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return self;
}
- (instancetype)initWithItem:(id)item title:(NSString *)title imageProvider:(id)imageProvider iconProvider:(id)iconProvider
{
    self = [super init];
    if (self != nil) {
        _item = item;
        _title = [title copy];
        _imageProvider = imageProvider;
        _iconProvider = iconProvider;
    }
    return self;
}
- (instancetype)initWithItem:(id)item linkMetadata:(id)metadata
{
    self = [self initWithItem:item title:nil imageProvider:nil iconProvider:nil];
    if (self != nil)
        _linkMetadata = metadata;
    return self;
}
- (id)item { return _item; }
- (id)representedActivityItem { return _item; }
- (NSString *)title { return _title; }
- (id)imageProvider { return _imageProvider ?: objc_getAssociatedObject(self, &PearsPreviewImageKey); }
- (id)iconProvider { return _iconProvider ?: objc_getAssociatedObject(self, &PearsPreviewIconKey); }
- (id)linkMetadata { return _linkMetadata; }
- (NSString *)description
{
    return [NSString stringWithFormat:@"<%@: item=%@ title=%@>",
        NSStringFromClass([self class]), _item, _title];
}
@end
