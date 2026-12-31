// SPDX-License-Identifier: MIT
#import <AppKit/NSViewLayoutFeedbackLoopDebugger.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSThread.h>
static NSString *const NSLayoutDebuggerThreadKey = @"org.pears.AppKit.layout-feedback-debugger";
@implementation _NSViewLayoutFeedbackLoopDebugger
+ (void)createLayoutFeedbackLoopDebuggerForUnitTests {
    [NSThread.currentThread.threadDictionary setObject:[self new] forKey:NSLayoutDebuggerThreadKey];
}
+ (void)destroyLayoutFeedbackLoopDebuggerForUnitTests {
    [NSThread.currentThread.threadDictionary removeObjectForKey:NSLayoutDebuggerThreadKey];
}
- (void)dumpInfoWithInfoCollectionSuccess:(signed char)success { (void)success; }
- (id)topLevelViewHierarchyTrace { return self.currentLayoutView ? @[self.currentLayoutView] : @[]; }
- (id)turningPointViewsCreateIfNecessary { return @[]; }
- (id)viewsWithChangingGeometryCreateIfNecessary { return @[]; }
- (id)viewsWithVariableChangesTriggeringLayoutCreateIfNecessary { return @[]; }
@end
