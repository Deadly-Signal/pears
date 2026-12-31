// SPDX-License-Identifier: MIT
#import <AppKit/NSHelpManager.h>
#import <Foundation/NSBundle.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSNotification.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSObject.h>
#import <Foundation/NSMapTable.h>
#import <Foundation/NSString.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSEnumerator.h>
#import <Foundation/NSURL.h>
#import <Foundation/NSPathUtilities.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <Foundation/NSCharacterSet.h>
#import <dlfcn.h>

static char NSHelpManagerContextHelpModeKey;
static char NSHelpManagerContextHelpTargetKey;
static NSHelpManager *NSHelpManagerSharedInstance;
typedef void (*NSHelpManagerOpenAnchorFunction)(NSString *, NSString *);

static NSHelpManagerOpenAnchorFunction NSHelpManagerAppleHelpOpenAnchor(void)
{
    static NSHelpManagerOpenAnchorFunction function;
    static BOOL lookedUp;
    @synchronized([NSHelpManager class]) {
        if (!lookedUp) {
            lookedUp = YES;
            function = (NSHelpManagerOpenAnchorFunction)dlsym(RTLD_DEFAULT,
                                                               "AHLookupAnchor");
        }
    }
    return function;
}

static NSString *NSHelpManagerEscapeQueryValue(NSString *value)
{
    NSMutableCharacterSet *allowed =
        [[NSCharacterSet URLQueryAllowedCharacterSet] mutableCopy];
    [allowed removeCharactersInString:@"&=+#"];
    return [value stringByAddingPercentEncodingWithAllowedCharacters:allowed];
}

static BOOL NSHelpManagerIsSafeHelpBookComponent(NSString *component)
{
    if (![component isKindOfClass:[NSString class]] || [component length] == 0 ||
        [component isAbsolutePath] ||
        [component rangeOfString:@"/"].location != NSNotFound ||
        [component rangeOfString:@"\\"].location != NSNotFound ||
        [component rangeOfString:@":"].location != NSNotFound) {
        return NO;
    }
    return ![component isEqualToString:@"."] &&
        ![component isEqualToString:@".."];
}

static NSURL *NSHelpManagerHelpBookURL(NSDictionary *registration)
{
    NSString *bundlePath = [registration objectForKey:@"BundlePath"];
    NSString *folder = [registration objectForKey:@"CFBundleHelpBookFolder"];
    if (![bundlePath isKindOfClass:[NSString class]] ||
        ![folder isKindOfClass:[NSString class]])
        return nil;
    NSString *path = [bundlePath stringByAppendingPathComponent:folder];
    path = [path stringByAppendingPathComponent:
        [registration objectForKey:@"CFBundleHelpBookName"]];
    NSString *standardized = [path stringByStandardizingPath];
    if (![standardized hasPrefix:[bundlePath stringByAppendingString:@"/"]])
        return nil;
    return [NSURL fileURLWithPath:standardized];
}

NSNotificationName const NSContextHelpModeDidActivateNotification =
    @"NSContextHelpModeDidActivateNotification";
NSNotificationName const NSContextHelpModeDidDeactivateNotification =
    @"NSContextHelpModeDidDeactivateNotification";

@implementation NSHelpManager

- (void)setContextHelp:(NSString *)help forObject:(id)object
{
    if (object == nil) {
        return;
    }

    @synchronized(self) {
        if (_helpMapTable == nil) {
            _helpMapTable = [NSMapTable strongToStrongObjectsMapTable];
        }
        if (help == nil) {
            [_helpMapTable removeObjectForKey:object];
        } else {
            [_helpMapTable setObject:[help copy] forKey:object];
        }
    }
}

- (NSString *)contextHelpForObject:(id)object
{
    if (object == nil) {
        return nil;
    }

    @synchronized(self) {
        NSString *help = [_helpMapTable objectForKey:object];
        return [help isKindOfClass:[NSString class]] ? help : nil;
    }
}

- (void)removeContextHelpForObject:(id)object
{
    if (object == nil) {
        return;
    }

    @synchronized(self) {
        [_helpMapTable removeObjectForKey:object];
        [_keyMapTable removeObjectForKey:object];
    }
}

- (void)_removeHelpKeyForObject:(id)object
{
    if (object == nil) return;
    @synchronized(self) {
        [_keyMapTable removeObjectForKey:object];
    }
}

- (void)setHelpAnchor:(NSString *)anchor inBook:(NSString *)book forObject:(id)object
{
    if (object == nil) {
        return;
    }

    @synchronized(self) {
        if (anchor == nil) {
            [_keyMapTable removeObjectForKey:object];
            return;
        }
        if (![anchor isKindOfClass:[NSString class]] || [anchor length] == 0 ||
            (book != nil && ![book isKindOfClass:[NSString class]])) {
            return;
        }
        if (_keyMapTable == nil) {
            _keyMapTable = [NSMapTable strongToStrongObjectsMapTable];
        }
        NSDictionary *helpKey = book == nil
            ? @{@"anchor": [anchor copy]}
            : @{@"anchor": [anchor copy], @"book": [book copy]};
        [_keyMapTable setObject:helpKey forKey:object];
    }
}

- (NSString *)helpAnchorForObject:(id)object
{
    if (object == nil) {
        return nil;
    }
    @synchronized(self) {
        id anchor = [[_keyMapTable objectForKey:object] objectForKey:@"anchor"];
        return [anchor isKindOfClass:[NSString class]] ? anchor : nil;
    }
}

- (NSString *)helpBookForObject:(id)object
{
    if (object == nil) {
        return nil;
    }
    @synchronized(self) {
        id book = [[_keyMapTable objectForKey:object] objectForKey:@"book"];
        return [book isKindOfClass:[NSString class]] ? book : nil;
    }
}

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
    BOOL changed = NO;
    @synchronized(self) {
        BOOL previous = [objc_getAssociatedObject(self, &NSHelpManagerContextHelpModeKey)
            boolValue];
        if (previous != active) {
            objc_setAssociatedObject(self, &NSHelpManagerContextHelpModeKey,
                                     @(active), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            changed = YES;
        }
    }
    if (changed) {
        if (!active) {
            objc_setAssociatedObject(self, &NSHelpManagerContextHelpTargetKey,
                                     nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        NSNotificationName notificationName = active
            ? NSContextHelpModeDidActivateNotification
            : NSContextHelpModeDidDeactivateNotification;
        [[NSNotificationCenter defaultCenter] postNotificationName:notificationName
                                                            object:self];
    }
}

- (BOOL)registerHelpBook
{
    NSBundle *bundle = [NSBundle mainBundle];
    if (bundle == nil) {
        return NO;
    }
    return [self registerBooksInBundle:bundle];
}

- (BOOL)registerBooksInBundle:(NSBundle *)bundle
{
    if (bundle == nil || ![bundle respondsToSelector:@selector(infoDictionary)] ||
        ![bundle respondsToSelector:@selector(bundleURL)]) {
        return NO;
    }
    NSDictionary *info = [bundle infoDictionary];
    if (![info isKindOfClass:[NSDictionary class]]) {
        return NO;
    }
    id bookName = [info objectForKey:@"CFBundleHelpBookName"];
    id bookFolder = [info objectForKey:@"CFBundleHelpBookFolder"];
    if (!NSHelpManagerIsSafeHelpBookComponent(bookName)) {
        return NO;
    }
    if (bookFolder != nil) {
        if (![bookFolder isKindOfClass:[NSString class]]) {
            return NO;
        }
        if ([bookFolder length] != 0) {
            if ([bookFolder isAbsolutePath] ||
                [bookFolder rangeOfString:@"\\"].location != NSNotFound ||
                [bookFolder rangeOfString:@":"].location != NSNotFound) {
                return NO;
            }
            for (NSString *component in [bookFolder componentsSeparatedByString:@"/"]) {
                if (!NSHelpManagerIsSafeHelpBookComponent(component)) {
                    return NO;
                }
            }
        }
    }
    NSURL *bundleURL = [bundle bundleURL];
    if (![bundleURL isKindOfClass:[NSURL class]] ||
        ![[bundleURL scheme] isEqualToString:@"file"] ||
        [[bundleURL path] length] == 0) {
        return NO;
    }
    NSString *folder = bookFolder == nil ? @"" : bookFolder;
    NSString *standardizedPath = [[bundleURL path] stringByStandardizingPath];
    if ([standardizedPath length] == 0 || ![standardizedPath isAbsolutePath]) {
        return NO;
    }

    @synchronized(self) {
        if (_bundleMapTable == nil) {
            _bundleMapTable = [NSMapTable strongToStrongObjectsMapTable];
        }
        NSDictionary *registration = @{
            @"CFBundleHelpBookName": [bookName copy],
            @"CFBundleHelpBookFolder": [folder copy],
            @"BundlePath": standardizedPath
        };
        [_bundleMapTable setObject:registration forKey:bundle];
    }
    return YES;
}

- (NSArray *)_registeredHelpBookBundles
{
    @synchronized(self) {
        if (_bundleMapTable == nil) {
            return @[];
        }
        // Return a stable snapshot so callers cannot observe registry mutation.
        return [[_bundleMapTable keyEnumerator] allObjects];
    }
}

- (void)_cleanupHelpForQuit
{
    @synchronized(self) {
        [_helpMapTable removeAllObjects];
        [_keyMapTable removeAllObjects];
        [_bundleMapTable removeAllObjects];
        _helpBundle = nil;
        _helpWindow = nil;
        _shadowWindow = nil;
        _evtWindow = nil;
    }
    [[self class] setContextHelpModeActive:NO];
}

- (NSBundle *)_helpBundleForObject:(id)object
{
    NSString *requestedBook = [self helpBookForObject:object];
    NSBundle *mainBundle = [NSBundle mainBundle];
    @synchronized(self) {
        if (_bundleMapTable == nil) {
            return nil;
        }

        NSArray *bundles = [[_bundleMapTable keyEnumerator] allObjects];
        if ([requestedBook length] != 0) {
            for (NSBundle *bundle in bundles) {
                NSDictionary *registration = [_bundleMapTable objectForKey:bundle];
                id registeredBook = [registration objectForKey:@"CFBundleHelpBookName"];
                if ([registeredBook isKindOfClass:[NSString class]] &&
                    [registeredBook isEqualToString:requestedBook]) {
                    return bundle;
                }
            }
            return nil;
        }

        // Tahoe's object lookup falls back to the main bundle when no object-specific
        // help book is associated. Only return it if it has been registered.
        if (mainBundle != nil && [_bundleMapTable objectForKey:mainBundle] != nil) {
            return mainBundle;
        }
    }
    return nil;
}

- (void)showHelp:(id)sender
{
    NSString *help = [self contextHelpForObject:sender];
    if ([help length] != 0) {
        Class workspaceClass = objc_getClass("NSWorkspace");
        SEL sharedSelector = NSSelectorFromString(@"sharedWorkspace");
        id workspace = [workspaceClass respondsToSelector:sharedSelector]
            ? ((id (*)(id, SEL))objc_msgSend)(workspaceClass, sharedSelector) : nil;
        SEL openSelector = NSSelectorFromString(@"openURL:");
        NSString *encoded = NSHelpManagerEscapeQueryValue(help);
        NSURL *url = encoded == nil ? nil : [NSURL URLWithString:
            [@"x-apple-help://search?query=" stringByAppendingString:encoded]];
        if ([workspace respondsToSelector:openSelector] && url != nil) {
            ((BOOL (*)(id, SEL, id))objc_msgSend)(workspace, openSelector, url);
        }
        return;
    }
    NSString *anchor = [self helpAnchorForObject:sender];
    if (anchor != nil) [self openHelpAnchor:anchor inBook:[self helpBookForObject:sender]];
    else if ([[self class] isContextHelpModeActive])
        [[self class] setContextHelpModeActive:NO];
}

- (void)openHelpAnchor:(NSString *)anchor inBook:(NSString *)book
{
    if (![anchor isKindOfClass:[NSString class]] || [anchor length] == 0 ||
        (book != nil && ![book isKindOfClass:[NSString class]])) {
        return;
    }

    if (book != nil && !NSHelpManagerIsSafeHelpBookComponent(book)) return;
    NSHelpManagerOpenAnchorFunction openAnchor = NSHelpManagerAppleHelpOpenAnchor();
    if (openAnchor != NULL) {
        openAnchor(anchor, book);
        return;
    }
    NSBundle *bundle = nil;
    @synchronized(self) {
        if (_bundleMapTable != nil) {
            for (NSBundle *candidate in [[_bundleMapTable keyEnumerator] allObjects]) {
                NSDictionary *registration = [_bundleMapTable objectForKey:candidate];
                if ((book == nil && candidate == [NSBundle mainBundle]) ||
                    [[registration objectForKey:@"CFBundleHelpBookName"]
                        isEqualToString:book]) {
                    bundle = candidate;
                    _helpBundle = candidate;
                    break;
                }
            }
        }
    }
    if (bundle == nil)
        return;
    NSDictionary *registration = nil;
    @synchronized(self) {
        registration = [_bundleMapTable objectForKey:bundle];
    }
    NSURL *helpURL = NSHelpManagerHelpBookURL(registration);
    if (helpURL == nil)
        return;
    NSString *fragment = [anchor stringByAddingPercentEncodingWithAllowedCharacters:
        [NSCharacterSet URLFragmentAllowedCharacterSet]];
    NSString *base = [helpURL absoluteString];
    NSString *resolvedString = [base stringByAppendingString:
        [@"#" stringByAppendingString:fragment ?: @""]];
    NSURL *resolvedURL = [NSURL URLWithString:resolvedString];
    Class workspaceClass = objc_getClass("NSWorkspace");
    SEL sharedSelector = NSSelectorFromString(@"sharedWorkspace");
    id workspace = [workspaceClass respondsToSelector:sharedSelector]
        ? ((id (*)(id, SEL))objc_msgSend)(workspaceClass, sharedSelector) : nil;
    SEL openSelector = NSSelectorFromString(@"openURL:");
    if (resolvedURL != nil && [workspace respondsToSelector:openSelector])
        ((BOOL (*)(id, SEL, id))objc_msgSend)(workspace, openSelector, resolvedURL);
}

- (void)findString:(NSString *)string inBook:(NSString *)book
{
    if (![string isKindOfClass:[NSString class]] || string.length == 0 ||
        (book != nil && ![book isKindOfClass:[NSString class]]))
        return;
    NSString *query = NSHelpManagerEscapeQueryValue(string);
    if (query == nil)
        return;
    NSString *urlString = [@"x-apple-help://search?query=" stringByAppendingString:query];
    if (book.length != 0) {
        NSString *encodedBook = NSHelpManagerEscapeQueryValue(book);
        if (encodedBook == nil)
            return;
        urlString = [urlString stringByAppendingString:
            [@"&book=" stringByAppendingString:encodedBook]];
    }
    NSURL *url = [NSURL URLWithString:urlString];
    Class workspaceClass = objc_getClass("NSWorkspace");
    SEL sharedSelector = NSSelectorFromString(@"sharedWorkspace");
    id workspace = [workspaceClass respondsToSelector:sharedSelector]
        ? ((id (*)(id, SEL))objc_msgSend)(workspaceClass, sharedSelector) : nil;
    SEL openSelector = NSSelectorFromString(@"openURL:");
    if (url != nil && [workspace respondsToSelector:openSelector])
        ((BOOL (*)(id, SEL, id))objc_msgSend)(workspace, openSelector, url);
}

@end
