// SPDX-License-Identifier: MIT
#import <AppKit/NSFunctionRow.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>

static char PearsActiveFunctionRowsKey;
static char PearsFunctionRowDimmedKey;

@implementation NSFunctionRow
+ (NSMutableArray *)_mutableActiveRows
{
    NSMutableArray *rows = objc_getAssociatedObject(self, &PearsActiveFunctionRowsKey);
    if (!rows) {
        rows = [NSMutableArray array];
        objc_setAssociatedObject(self, &PearsActiveFunctionRowsKey, rows, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return rows;
}
+ (NSArray *)activeFunctionRows { return [[self _mutableActiveRows] copy]; }
+ (NSArray *)_topLevelFunctionRowViews { return [self activeFunctionRows]; }
+ (void)addActiveFunctionRow:(NSFunctionRow *)row
{
    if (row && ![[self _mutableActiveRows] containsObject:row]) [[self _mutableActiveRows] addObject:row];
}
+ (void)removeActiveFunctionRow:(NSFunctionRow *)row { if (row) [[self _mutableActiveRows] removeObjectIdenticalTo:row]; }
+ (void)markActiveFunctionRowsAsDimmed:(BOOL)dimmed
{
    objc_setAssociatedObject(self, &PearsFunctionRowDimmedKey, @(dimmed), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
// TODO: Implement factory and device access when the private DFR service/hardware is available.
+ (NSRect)defaultFrameForType:(NSInteger)type { (void)type; return NSZeroRect; }
+ (BOOL)isDynamicFunctionRowAvailable { return NO; }
+ (NSFunctionRow *)makeSystemFunctionRowForTouchBar:(id)bar systemType:(NSInteger)type { (void)bar; (void)type; return nil; }
+ (NSFunctionRow *)functionRowContentViewForContextID:(unsigned int)contextID { (void)contextID; return nil; }
- (id)device { return nil; }
- (id)touches { return @[]; }
- (NSPoint)convertPointFromDevice:(NSPoint)point { return point; }
- (NSPoint)convertPointToDevice:(NSPoint)point { return point; }
- (id)_dumpLayer { return nil; }
@end
