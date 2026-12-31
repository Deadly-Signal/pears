// SPDX-License-Identifier: MIT
#import <AppKit/NSSavePanelCustomAction.h>
#import <Foundation/NSURL.h>
#import <objc/message.h>
#import <objc/runtime.h>

static char PearsActionImageKey;
static char PearsActionHandlerKey;

@implementation NSSavePanelCustomAction

+ (instancetype)actionWithIdentifier:(NSString *)identifier
                       localizedTitle:(NSString *)title
{
    return [[self alloc] initWithIdentifier:identifier localizedTitle:title];
}

- (instancetype)initWithIdentifier:(NSString *)identifier
                     localizedTitle:(NSString *)title
{
    self = [super init];
    if (self != nil) {
        _identifier = [identifier copy];
        _localizedTitle = [title copy];
        _supportedContentTypes = @[];
    }
    return self;
}

- (NSString *)identifier { return _identifier; }
- (void)setIdentifier:(NSString *)value { _identifier = [value copy]; }
- (NSString *)localizedTitle { return _localizedTitle; }
- (void)setLocalizedTitle:(NSString *)value { _localizedTitle = [value copy]; }
- (NSArray *)supportedContentTypes { return _supportedContentTypes; }
- (void)setSupportedContentTypes:(NSArray *)value
{
    NSMutableArray *types = [NSMutableArray array];
    if ([value isKindOfClass:[NSArray class]]) {
        for (id type in value) {
            if ([type respondsToSelector:
                    sel_registerName("preferredFilenameExtension")])
                [types addObject:type];
        }
    }
    _supportedContentTypes = [types copy];
}
- (BOOL)supportsMultipleItems { return _supportsMultipleItems != 0; }
- (void)setSupportsMultipleItems:(BOOL)value
{
    _supportsMultipleItems = value ? 1 : 0;
}
- (id)owningPanel { return _owningPanel; }
- (void)setOwningPanel:(id)value { _owningPanel = value; }
- (id)image { return objc_getAssociatedObject(self, &PearsActionImageKey); }
- (void)setImage:(id)value
{
    objc_setAssociatedObject(self, &PearsActionImageKey, value,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (void (^)(NSArray *))handler
{
    return objc_getAssociatedObject(self, &PearsActionHandlerKey);
}
- (void)setHandler:(void (^)(NSArray *))value
{
    objc_setAssociatedObject(self, &PearsActionHandlerKey, [value copy],
                             OBJC_ASSOCIATION_COPY_NONATOMIC);
}

- (void)performWithURLs:(NSArray *)URLs
{
    if (![URLs isKindOfClass:[NSArray class]] || URLs.count == 0 ||
        (!self.supportsMultipleItems && URLs.count != 1))
        return;

    NSMutableArray *accepted = [NSMutableArray arrayWithCapacity:URLs.count];
    for (id candidate in URLs) {
        if (![candidate isKindOfClass:[NSURL class]] ||
            ![(NSURL *)candidate isFileURL])
            return;
        if (self.supportedContentTypes.count != 0) {
            NSString *extension = [(NSURL *)candidate pathExtension];
            BOOL supported = NO;
            for (id type in self.supportedContentTypes) {
                id (*send)(id, SEL) = (id (*)(id, SEL))objc_msgSend;
                NSString *expected = send(
                    type, sel_registerName("preferredFilenameExtension"));
                if ([expected isKindOfClass:[NSString class]] &&
                    [extension caseInsensitiveCompare:expected] ==
                        NSOrderedSame) {
                    supported = YES;
                    break;
                }
            }
            if (!supported)
                return;
        }
        [accepted addObject:candidate];
    }

    void (^handler)(NSArray *) = self.handler;
    if (handler != nil)
        handler([accepted copy]);
}

@end
