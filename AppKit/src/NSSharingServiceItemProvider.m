// SPDX-License-Identifier: MIT
#import <AppKit/NSSharingServiceItemProvider.h>
#import <AppKit/NSSharingServicePicker.h>
#import <objc/runtime.h>
#import <objc/message.h>

static char PearsSharingAttachmentsKey, PearsSharingPreviewImageKey;

@implementation NSSharingServiceItemProvider
- (instancetype)initWithPlaceholderItem:(id)item
{
    self = [super init];
    if (self != nil)
        placeholderItem = item;
    return self;
}
- (id)item { return providedItem ?: placeholderItem; }
- (NSArray *)attachmentFileURLs { return objc_getAssociatedObject(self, &PearsSharingAttachmentsKey); }
- (void)setAttachmentFileURLs:(NSArray *)value
{
    objc_setAssociatedObject(self, &PearsSharingAttachmentsKey, [value copy],
                             OBJC_ASSOCIATION_COPY_NONATOMIC);
}
- (id)previewImage { return objc_getAssociatedObject(self, &PearsSharingPreviewImageKey); }
- (void)setPreviewImage:(id)value
{
    objc_setAssociatedObject(self, &PearsSharingPreviewImageKey, value,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (id)placeholderItem { return placeholderItem; }
- (void)setPlaceholderItem:(id)value { placeholderItem = value; }
- (id)providedItem { return providedItem; }
- (void)setProvidedItem:(id)value { providedItem = value; }
- (NSString *)sharingServiceName { return sharingServiceName; }
- (void)setSharingServiceName:(NSString *)value { sharingServiceName = [value copy]; }
- (void)_setSharingServiceName:(NSString *)value { self.sharingServiceName = value; }
- (id)sharingServicePicker:(NSSharingServicePicker *)picker itemForSharingServiceName:(NSString *)name
{
    (void)picker;
    self.sharingServiceName = name;
    return self.item;
}
- (id)sharingServicePickerPlaceholderItem:(id)item
{
    if (item != nil)
        self.placeholderItem = item;
    return self.placeholderItem;
}
- (void)main
{
    if (self.cancelled)
        return;

    // Resolve the provider's item-source hook synchronously. Subclasses can
    // supply service-specific representations by overriding this method.
    id resolved = [self sharingServicePicker:nil
                       itemForSharingServiceName:self.sharingServiceName];
    if (resolved != nil && resolved != self)
        self.providedItem = resolved;
    if (self.cancelled)
        return;

    id item = self.item;
    SEL attachmentsSelector = @selector(attachmentFileURLs);
    if (item != nil && item != self &&
        [item respondsToSelector:attachmentsSelector]) {
        id (*getAttachments)(id, SEL) =
            (id (*)(id, SEL))objc_msgSend;
        NSArray *attachments = getAttachments(item, attachmentsSelector);
        if (attachments != nil)
            self.attachmentFileURLs = attachments;
    }
    // TODO: Load asynchronous, service-negotiated representations; the
    // public item-source surface available here exposes no request/completion
    // contract for that transport.
}
@end
