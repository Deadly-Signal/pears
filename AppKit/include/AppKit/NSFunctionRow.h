// SPDX-License-Identifier: MIT
#import <Foundation/NSObject.h>
#import <Foundation/NSGeometry.h>

@interface NSFunctionRow : NSObject
+ (NSArray *)activeFunctionRows;
+ (NSArray *)_topLevelFunctionRowViews;
+ (void)addActiveFunctionRow:(NSFunctionRow *)row;
+ (void)removeActiveFunctionRow:(NSFunctionRow *)row;
+ (void)markActiveFunctionRowsAsDimmed:(BOOL)dimmed;
+ (NSRect)defaultFrameForType:(NSInteger)type;
+ (BOOL)isDynamicFunctionRowAvailable;
+ (NSFunctionRow *)makeSystemFunctionRowForTouchBar:(id)bar systemType:(NSInteger)type;
+ (NSFunctionRow *)functionRowContentViewForContextID:(unsigned int)contextID;
- (id)device;
- (id)touches;
- (NSPoint)convertPointFromDevice:(NSPoint)point;
- (NSPoint)convertPointToDevice:(NSPoint)point;
- (id)_dumpLayer;
@end
