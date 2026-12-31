// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSView.h>
@interface _NSViewLayoutFeedbackLoopDebugger : NSObject
@property(retain, nonatomic) NSView *currentLayoutView;
+ (void)createLayoutFeedbackLoopDebuggerForUnitTests;
+ (void)destroyLayoutFeedbackLoopDebuggerForUnitTests;
- (void)dumpInfoWithInfoCollectionSuccess:(signed char)success;
- (id)topLevelViewHierarchyTrace;
- (id)turningPointViewsCreateIfNecessary;
- (id)viewsWithChangingGeometryCreateIfNecessary;
- (id)viewsWithVariableChangesTriggeringLayoutCreateIfNecessary;
@end
