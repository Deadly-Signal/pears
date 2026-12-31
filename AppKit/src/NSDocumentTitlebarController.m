// SPDX-License-Identifier: MIT
#import <AppKit/NSDocumentTitlebarController.h>
#import <Foundation/NSURL.h>
#import <objc/message.h>
#import <objc/runtime.h>

static char NSDocumentTitlebarStateKey;
@interface NSDocumentTitlebarState : NSObject
@property (nonatomic, weak) id document;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) NSURL *fileURL;
@property (nonatomic) BOOL edited;
@property (nonatomic) BOOL titleIsExplicit;
@end
@implementation NSDocumentTitlebarState
@end

@implementation NSDocumentTitlebarController
- (void)_synchronizeDocumentPresentation
{
    NSDocumentTitlebarState *state = [self _state];
    id document = state.document;
    id window = nil;
    SEL windowSelector = sel_registerName("window");
    if ([document respondsToSelector:windowSelector])
        window = ((id (*)(id, SEL))objc_msgSend)(document, windowSelector);
    if (document != nil) {
        SEL displayNameSelector = sel_registerName("displayName");
        SEL fileURLSelector = sel_registerName("fileURL");
        SEL editedSelector = sel_registerName("isDocumentEdited");
        if (!state.titleIsExplicit &&
            [document respondsToSelector:displayNameSelector])
            state.title = ((id (*)(id, SEL))objc_msgSend)(document,
                displayNameSelector);
        if ([document respondsToSelector:fileURLSelector])
            state.fileURL = ((id (*)(id, SEL))objc_msgSend)(document,
                fileURLSelector);
        if ([document respondsToSelector:editedSelector])
            state.edited = ((BOOL (*)(id, SEL))objc_msgSend)(document,
                editedSelector);
        SEL setEditedSelector = sel_registerName("setDocumentEdited:");
        if ([document respondsToSelector:setEditedSelector])
            ((void (*)(id, SEL, BOOL))objc_msgSend)(document,
                setEditedSelector, state.edited);
        else {
            SEL updateSelector = sel_registerName("updateChangeCount:");
            if ([document respondsToSelector:updateSelector])
                ((void (*)(id, SEL, NSUInteger))objc_msgSend)(document,
                    updateSelector, state.edited ? 0 : 2);
        }
    }
    SEL setTitle = sel_registerName("setTitle:");
    if ([window respondsToSelector:setTitle])
        ((void (*)(id, SEL, id))objc_msgSend)(window, setTitle,
                                               state.title ?: @"");
    SEL setEdited = sel_registerName("setDocumentEdited:");
    if ([window respondsToSelector:setEdited])
        ((void (*)(id, SEL, BOOL))objc_msgSend)(window, setEdited,
                                                 state.edited);
    SEL setRepresentedURL = sel_registerName("setRepresentedURL:");
    if ([window respondsToSelector:setRepresentedURL])
        ((void (*)(id, SEL, id))objc_msgSend)(window, setRepresentedURL,
                                               state.fileURL);
}
- (NSDocumentTitlebarState *)_state
{
    NSDocumentTitlebarState *state = objc_getAssociatedObject(self, &NSDocumentTitlebarStateKey);
    if (!state) {
        state = [NSDocumentTitlebarState new];
        objc_setAssociatedObject(self, &NSDocumentTitlebarStateKey, state, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return state;
}
- (id)document { return [self _state].document; }
- (void)setDocument:(id)value
{
    [self _state].document = value;
    [self _synchronizeDocumentPresentation];
}
- (NSString *)title { return [self _state].title ?: @""; }
- (void)setTitle:(NSString *)value
{
    [self _state].title = [value copy] ?: @"";
    [self _state].titleIsExplicit = YES;
    [self _synchronizeDocumentPresentation];
}
- (BOOL)documentEdited { return [self _state].edited; }
- (void)setDocumentEdited:(BOOL)value
{
    [self _state].edited = value;
    [self _synchronizeDocumentPresentation];
}
- (NSURL *)fileURL { return [self _state].fileURL; }
- (void)setFileURL:(NSURL *)value
{
    [self _state].fileURL = value;
    [self _synchronizeDocumentPresentation];
}
- (BOOL)newExtension:(NSString *)extension isAppropriateForUTType:(id)type withOldExtension:(NSString *)oldExtension
{
    if (extension.length == 0 || [extension rangeOfString:@"/"].location != NSNotFound)
        return NO;
    if (oldExtension.length != 0 &&
        [extension caseInsensitiveCompare:oldExtension] == NSOrderedSame)
        return NO;

    SEL preferredExtensionSelector = sel_registerName("preferredFilenameExtension");
    if (type != nil && [type respondsToSelector:preferredExtensionSelector]) {
        NSString *preferred = ((id (*)(id, SEL))objc_msgSend)(type,
            preferredExtensionSelector);
        if (preferred.length != 0)
            return [extension caseInsensitiveCompare:preferred] == NSOrderedSame;
    }

    Class typeClass = objc_getClass("UTType");
    SEL factory = sel_registerName("typeWithFilenameExtension:");
    SEL conforms = sel_registerName("conformsToType:");
    if (type != nil && typeClass != Nil && [typeClass respondsToSelector:factory] &&
        [type respondsToSelector:conforms]) {
        id candidateType = ((id (*)(id, SEL, id))objc_msgSend)(typeClass,
            factory, extension);
        if (candidateType != nil)
            return ((BOOL (*)(id, SEL, id))objc_msgSend)(candidateType,
                conforms, type);
    }

    // Foundation builds without UniformTypeIdentifiers retain a string-only
    // fallback rather than rejecting otherwise usable document extensions.
    return YES;
}
@end
