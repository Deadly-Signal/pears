// SPDX-License-Identifier: MIT
// Checks local object help bookkeeping without implying AppleHelp presentation.
#import <AppKit/NSHelpManager.h>
#import <Foundation/NSString.h>
#import <Foundation/NSBundle.h>
#import <Foundation/NSNotification.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSURL.h>
#import <Foundation/NSArray.h>

@interface NSHelpManagerTestBundle : NSBundle {
    NSDictionary *_testInfo;
    NSURL *_testURL;
}
- (instancetype)initWithInfo:(NSDictionary *)info URL:(NSURL *)url;
@end

@implementation NSHelpManagerTestBundle
- (instancetype)initWithInfo:(NSDictionary *)info URL:(NSURL *)url
{
    self = [super init];
    if (self != nil) {
        _testInfo = [info copy];
        _testURL = [url copy];
    }
    return self;
}
- (NSDictionary *)infoDictionary { return _testInfo; }
- (NSURL *)bundleURL { return _testURL; }
@end

@interface NSHelpModeObserver : NSObject {
@public
    NSUInteger activationCount;
    NSUInteger deactivationCount;
}
- (void)didActivate:(NSNotification *)notification;
- (void)didDeactivate:(NSNotification *)notification;
@end

@implementation NSHelpModeObserver
- (void)didActivate:(NSNotification *)notification
{
    (void)notification;
    activationCount++;
}

- (void)didDeactivate:(NSNotification *)notification
{
    (void)notification;
    deactivationCount++;
}
@end

int main(void)
{
    NSHelpManager *manager = [NSHelpManager sharedHelpManager];
    if (manager == nil || manager != [NSHelpManager sharedHelpManager])
        return 1;

    NSObject *object = [[NSObject alloc] init];
    if ([manager contextHelpForObject:object] != nil)
        return 2;
    [manager setContextHelp:@"A short help description." forObject:object];
    if (![[manager contextHelpForObject:object]
            isEqualToString:@"A short help description."])
        return 3;
    [manager setHelpAnchor:@"intro" inBook:@"ExampleHelp" forObject:object];
    if (![[manager helpAnchorForObject:object] isEqualToString:@"intro"] ||
        ![[manager helpBookForObject:object] isEqualToString:@"ExampleHelp"])
        return 13;
    [manager setHelpAnchor:@"details" inBook:nil forObject:object];
    if (![[manager helpAnchorForObject:object] isEqualToString:@"details"] ||
        [manager helpBookForObject:object] != nil)
        return 14;
    [manager setHelpAnchor:@"" inBook:@"ExampleHelp" forObject:object];
    if (![[manager helpAnchorForObject:object] isEqualToString:@"details"])
        return 15;
    [manager setContextHelp:nil forObject:object];
    if ([manager contextHelpForObject:object] != nil)
        return 4;

    [manager setHelpAnchor:@"stale" inBook:@"ExampleHelp" forObject:object];
    [manager setContextHelp:@"Temporary help." forObject:object];
    [manager removeContextHelpForObject:object];
    if ([manager contextHelpForObject:object] != nil ||
        [manager contextHelpForObject:nil] != nil ||
        [manager helpAnchorForObject:object] != nil)
        return 5;
    [manager setContextHelp:@"Ignored." forObject:nil];
    [manager removeContextHelpForObject:nil];
    if ([manager registerBooksInBundle:nil])
        return 6;
    NSURL *bundleURL = [NSURL fileURLWithPath:@"/Applications/Example.app"];
    NSHelpManagerTestBundle *validBundle = [[NSHelpManagerTestBundle alloc]
        initWithInfo:@{@"CFBundleHelpBookName": @"ExampleHelp",
                       @"CFBundleHelpBookFolder": @"Resources/Help"}
        URL:bundleURL];
    if (![manager registerBooksInBundle:validBundle])
        return 10;
    [manager setHelpAnchor:@"intro" inBook:@"ExampleHelp" forObject:object];
    if ([manager _helpBundleForObject:object] != validBundle)
        return 18;
    [manager setHelpAnchor:@"missing" inBook:@"UnregisteredHelp" forObject:object];
    if ([manager _helpBundleForObject:object] != nil)
        return 19;
    [manager setHelpAnchor:nil inBook:nil forObject:object];
    NSArray *registeredBundles = [manager _registeredHelpBookBundles];
    if ([registeredBundles count] != 1 || [registeredBundles objectAtIndex:0] != validBundle)
        return 16;
    NSHelpManagerTestBundle *traversalBundle = [[NSHelpManagerTestBundle alloc]
        initWithInfo:@{@"CFBundleHelpBookName": @"ExampleHelp",
                       @"CFBundleHelpBookFolder": @"Resources/../Secrets"}
        URL:bundleURL];
    if ([manager registerBooksInBundle:traversalBundle])
        return 11;
    NSHelpManagerTestBundle *invalidNameBundle = [[NSHelpManagerTestBundle alloc]
        initWithInfo:@{@"CFBundleHelpBookName": @"../Outside"}
        URL:bundleURL];
    if ([manager registerBooksInBundle:invalidNameBundle])
        return 12;
    if ([[manager _registeredHelpBookBundles] count] != 1)
        return 17;

    NSHelpModeObserver *observer = [[NSHelpModeObserver alloc] init];
    NSNotificationCenter *center = [NSNotificationCenter defaultCenter];
    [center addObserver:observer selector:@selector(didActivate:)
                   name:NSContextHelpModeDidActivateNotification object:[NSHelpManager class]];
    [center addObserver:observer selector:@selector(didDeactivate:)
                   name:NSContextHelpModeDidDeactivateNotification object:[NSHelpManager class]];
    [NSHelpManager setContextHelpModeActive:NO];
    if ([NSHelpManager isContextHelpModeActive])
        return 7;
    [NSHelpManager setContextHelpModeActive:YES];
    [NSHelpManager setContextHelpModeActive:YES];
    if (![NSHelpManager isContextHelpModeActive] || observer->activationCount != 1 ||
        observer->deactivationCount != 0)
        return 8;
    [NSHelpManager setContextHelpModeActive:NO];
    if ([NSHelpManager isContextHelpModeActive] || observer->deactivationCount != 1)
        return 9;
    [center removeObserver:observer];
    return 0;
}
