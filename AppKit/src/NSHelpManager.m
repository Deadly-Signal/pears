// SPDX-License-Identifier: MIT
#import <AppKit/NSHelpManager.h>
#import <Foundation/NSBundle.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSObject.h>
#import <Foundation/NSString.h>
#import <objc/runtime.h>

static char NSHelpManagerContextHelpModeKey;
static NSHelpManager *NSHelpManagerSharedInstance;

@implementation NSHelpManager

+ (instancetype)sharedHelpManager
{
    @synchronized(self) {
        if (NSHelpManagerSharedInstance == nil) {
            NSHelpManagerSharedInstance = [[self alloc] init];
        }
        return NSHelpManagerSharedInstance;
    }
}

+ (BOOL)isContextHelpModeActive
{
    @synchronized(self) {
        return [objc_getAssociatedObject(self, &NSHelpManagerContextHelpModeKey) boolValue];
    }
}

+ (void)setContextHelpModeActive:(BOOL)active
{
    @synchronized(self) {
        objc_setAssociatedObject(self, &NSHelpManagerContextHelpModeKey,
                                 @(active), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
}

- (BOOL)registerHelpBook
{
    NSBundle *bundle = [NSBundle mainBundle];
    if (bundle == nil || ![bundle respondsToSelector:@selector(infoDictionary)]) {
        return NO;
    }

    NSDictionary *info = [bundle infoDictionary];
    if (![info isKindOfClass:[NSDictionary class]]) {
        return NO;
    }
    id bookName = [info objectForKey:@"CFBundleHelpBookName"];
    id bookFolder = [info objectForKey:@"CFBundleHelpBookFolder"];
    if (![bookName isKindOfClass:[NSString class]] || [bookName length] == 0) {
        return NO;
    }
    if (bookFolder != nil && ![bookFolder isKindOfClass:[NSString class]]) {
        return NO;
    }

    // TODO: Register validated bundle metadata with the platform Help service.
    return YES;
}

- (void)showHelp:(id)sender
{
    (void)sender;
    // TODO: Resolve the sender's context-help key and present the Help window.
}

- (void)openHelpAnchor:(NSString *)anchor inBook:(NSString *)book
{
    if (![anchor isKindOfClass:[NSString class]] || [anchor length] == 0 ||
        (book != nil && ![book isKindOfClass:[NSString class]])) {
        return;
    }

    // TODO: Dispatch the validated anchor/book pair to AppleHelp.
}

@end
