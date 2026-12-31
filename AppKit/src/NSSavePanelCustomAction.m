// SPDX-License-Identifier: MIT
#import <AppKit/NSSavePanelCustomAction.h>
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
    _supportedContentTypes = [value copy] ?: @[];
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

@end
