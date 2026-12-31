// SPDX-License-Identifier: MIT
#import <AppKit/NSDisplayOperationStack.h>
static NSString *const NSDisplayStackKey = @"org.pears.AppKit.display-operation-stack";
@implementation _NSDisplayOperationStack {
    NSMutableArray *_windows;
}
+ (id)currentThreadDisplayOperationStack {
    NSMutableDictionary *thread = NSThread.currentThread.threadDictionary;
    _NSDisplayOperationStack *stack = thread[NSDisplayStackKey];
    if (!stack) { stack = [self new]; thread[NSDisplayStackKey] = stack; }
    return stack;
}
+ (signed char)anyThreadHasActiveDisplayOperationForWindow:(id)window { (void)window; return 0; }
- (instancetype)init { if ((self = [super init])) _windows = [NSMutableArray array]; return self; }
- (unsigned long long)count { return _windows.count; }
- (void)enterDisplayOperationForWindow:(id)window windowRegion:(id)region { (void)region; if (window) [_windows addObject:window]; }
- (void)exitDisplayOperationForWindow:(id)window { if (_windows.lastObject == window) [_windows removeLastObject]; }
- (id)windowBeingDrawn { return _windows.lastObject; }
@end
