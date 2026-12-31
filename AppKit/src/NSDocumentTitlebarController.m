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
@end
@implementation NSDocumentTitlebarState
@end

@implementation NSDocumentTitlebarController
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
- (void)setDocument:(id)value { [self _state].document = value; }
- (NSString *)title { return [self _state].title ?: @""; }
- (void)setTitle:(NSString *)value { [self _state].title = [value copy] ?: @""; }
- (BOOL)documentEdited { return [self _state].edited; }
- (void)setDocumentEdited:(BOOL)value { [self _state].edited = value; }
- (NSURL *)fileURL { return [self _state].fileURL; }
- (void)setFileURL:(NSURL *)value { [self _state].fileURL = value; }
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
