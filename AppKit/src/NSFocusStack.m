// SPDX-License-Identifier: MIT
#import <AppKit/NSFocusStack.h>
#import <AppKit/NSView.h>
#import <AppKit/NSWindow.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSMutableArray.h>

@interface NSFocusStackEntry : NSObject
@property(nonatomic, weak) NSView *view;
@property(nonatomic, weak) NSWindow *window;
@end
@implementation NSFocusStackEntry
@end

static NSFocusStack *NSCurrentFocusStack;
static NSMutableArray *NSCurrentFocusStackEntries;

@implementation NSFocusStack
+ (instancetype)currentFocusStack
{
    @synchronized(self) {
        if (NSCurrentFocusStack == nil)
            NSCurrentFocusStack = [[self alloc] init];
        return NSCurrentFocusStack;
    }
}
- (instancetype)init
{
    self = [super init];
    if (self != nil) {
        @synchronized([NSFocusStack class]) {
            if (NSCurrentFocusStackEntries == nil)
                NSCurrentFocusStackEntries = [[NSMutableArray alloc] init];
            _stack = (__bridge struct __CFArray *)NSCurrentFocusStackEntries;
        }
        _topIndex = -1;
    }
    return self;
}
- (NSMutableArray *)entries
{
    return (__bridge NSMutableArray *)_stack;
}
- (void)focusView:(NSView *)view inWindow:(NSWindow *)window
{
    if (view == nil || window == nil)
        return;
    NSFocusStackEntry *entry = [[NSFocusStackEntry alloc] init];
    entry.view = view;
    entry.window = window;
    [[self entries] addObject:entry];
    _topIndex = (long long)[[self entries] count] - 1;
}
- (void)unfocusView:(NSView *)view
{
    NSMutableArray *entries = [self entries];
    for (NSInteger index = (NSInteger)entries.count - 1; index >= 0; index--) {
        NSFocusStackEntry *entry = entries[(NSUInteger)index];
        if (entry.view == view) {
            [entries removeObjectAtIndex:(NSUInteger)index];
            break;
        }
    }
    _topIndex = (long long)entries.count - 1;
}
- (void)popTopView
{
    NSMutableArray *entries = [self entries];
    if (entries.count != 0)
        [entries removeLastObject];
    _topIndex = (long long)entries.count - 1;
}
- (NSView *)focusedView
{
    NSMutableArray *entries = [self entries];
    while (entries.count != 0) {
        NSFocusStackEntry *entry = entries.lastObject;
        if (entry.view != nil && entry.window != nil)
            return entry.view;
        [entries removeLastObject];
    }
    _topIndex = -1;
    return nil;
}
- (void)performWithFocusView:(NSView *)view inWindow:(NSWindow *)window
                  usingBlock:(void (^)(void))block
{
    if (block == nil)
        return;
    [self focusView:view inWindow:window];
    @try {
        block();
    } @finally {
        [self popTopView];
    }
}
@end
