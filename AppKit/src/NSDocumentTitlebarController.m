// SPDX-License-Identifier: MIT
#import <AppKit/NSDocumentTitlebarController.h>
#import <Foundation/NSURL.h>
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
    // TODO: UTType-specific conformance and preferred-extension checks remain
    // unavailable; keep the conservative string-only fallback below.
    (void)type;
    if (extension.length == 0) return NO;
    return oldExtension.length == 0 || [extension caseInsensitiveCompare:oldExtension] != NSOrderedSame;
}
@end
