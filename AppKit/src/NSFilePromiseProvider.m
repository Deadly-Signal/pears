// SPDX-License-Identifier: MIT
#import <AppKit/NSFilePromiseProvider.h>
#import <AppKit/NSPasteboard.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSURL.h>
#import <objc/runtime.h>

static char NSFilePromiseProviderPasteboardKey;

@implementation NSFilePromiseProvider
- (instancetype)initWithFileType:(NSString *)type delegate:(id<NSFilePromiseProviderDelegate>)delegate
{
    self = [super init];
    if (self != nil) {
        _fileType = [type copy];
        _delegate = delegate;
    }
    return self;
}
- (NSString *)fileType { return _fileType; }
- (void)setFileType:(NSString *)type { _fileType = [type copy]; }
- (id<NSFilePromiseProviderDelegate>)delegate { return _delegate; }
- (void)setDelegate:(id<NSFilePromiseProviderDelegate>)delegate { _delegate = delegate; }
- (id)userInfo { return _userInfo; }
- (void)setUserInfo:(id)value { _userInfo = value; }
- (NSArray *)writableTypesForPasteboard:(NSPasteboard *)pasteboard
{
    (void)pasteboard;
    return _fileType != nil ? @[_fileType] : @[];
}
- (unsigned long long)writingOptionsForType:(NSString *)type pasteboard:(NSPasteboard *)pasteboard
{
    (void)type;
    (void)pasteboard;
    return 0;
}
- (BOOL)writeToPasteboard:(NSPasteboard *)pasteboard
{
    if (pasteboard == nil || _fileType == nil)
        return NO;
    objc_setAssociatedObject(self, &NSFilePromiseProviderPasteboardKey, pasteboard,
        OBJC_ASSOCIATION_ASSIGN);
    if ([pasteboard respondsToSelector:@selector(declareTypes:owner:)])
        [pasteboard declareTypes:@[_fileType] owner:self];
    return YES;
}
- (void)pasteboard:(NSPasteboard *)pasteboard item:(id)item provideDataForType:(NSString *)type
{
    (void)item;
    if (![type isEqualToString:_fileType])
        return;
    // TODO: Supply the system file-promise property list and coordinate the
    // delegate's write operation when the file-provider bridge is available.
    (void)pasteboard;
}
@end
