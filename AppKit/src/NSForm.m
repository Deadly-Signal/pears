// SPDX-License-Identifier: MIT
#import <AppKit/NSForm.h>
#import <AppKit/NSCell.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSArray.h>
#import <objc/runtime.h>
#import <math.h>
#import <string.h>

@interface NSMatrix (PearsNSFormRowOperations)
- (void)addRowWithCells:(NSArray *)cells;
- (void)insertRow:(NSInteger)row withCells:(NSArray *)cells;
- (void)removeRow:(NSInteger)row;
@end

static char PearsNSFormSelectedIndexKey;

static NSInteger PearsNSFormSelectedIndex(NSForm *form)
{
    NSNumber *index = objc_getAssociatedObject(form, &PearsNSFormSelectedIndexKey);
    return index == nil ? -1 : index.integerValue;
}

static void PearsNSFormSetSelectedIndex(NSForm *form, NSInteger index)
{
    objc_setAssociatedObject(form, &PearsNSFormSelectedIndexKey, @(index),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static NSSize PearsNSFormMatrixSize(NSForm *form, const char *name)
{
    Ivar ivar = class_getInstanceVariable([NSMatrix class], name);
    NSSize size = NSZeroSize;
    if (ivar != NULL)
        memcpy(&size, (const char *)(__bridge void *)form + ivar_getOffset(ivar),
               sizeof(size));
    return size;
}

static void PearsNSFormSetMatrixDimension(NSForm *form, const char *name,
                                          BOOL height, CGFloat value)
{
    Ivar ivar = class_getInstanceVariable([NSMatrix class], name);
    if (ivar == NULL) return;
    NSSize size = PearsNSFormMatrixSize(form, name);
    if (height) size.height = value;
    else size.width = value;
    memcpy((char *)(__bridge void *)form + ivar_getOffset(ivar), &size, sizeof(size));
}

@implementation NSForm

- (id)addEntry:(NSString *)title
{
    return [self insertEntry:title atIndex:self.numberOfRows];
}

- (NSInteger)indexOfSelectedItem
{
    return PearsNSFormSelectedIndex(self);
}

- (id)insertEntry:(NSString *)title atIndex:(NSInteger)index
{
    NSInteger rowCount = self.numberOfRows;
    if (index < 0 || index > rowCount) return nil;

    NSCell *cell = [[NSCell alloc] initTextCell:title ?: @""];
    if (index == rowCount) {
        [self addRowWithCells:@[cell]];
    } else {
        [self insertRow:index withCells:@[cell]];
    }
    NSInteger selected = PearsNSFormSelectedIndex(self);
    if (selected >= index) PearsNSFormSetSelectedIndex(self, selected + 1);
    return cell;
}

- (void)removeEntryAtIndex:(NSInteger)index
{
    NSInteger rowCount = self.numberOfRows;
    if (index < 0 || index >= rowCount) return;
    [self removeRow:index];

    NSInteger selected = PearsNSFormSelectedIndex(self);
    if (selected == index)
        PearsNSFormSetSelectedIndex(self, rowCount == 1 ? -1 :
                                    (NSInteger)MIN(index, rowCount - 2));
    else if (selected > index)
        PearsNSFormSetSelectedIndex(self, selected - 1);
}

- (void)setEntryWidth:(CGFloat)width
{
    if (!isfinite(width) || width < 0.0) return;
    PearsNSFormSetMatrixDimension(self, "_cellSize", NO, width);
    [self setNeedsDisplay:YES];
}

- (CGFloat)entryWidth
{
    return PearsNSFormMatrixSize(self, "_cellSize").width;
}

- (void)setInterlineSpacing:(CGFloat)spacing
{
    if (!isfinite(spacing) || spacing < 0.0) return;
    PearsNSFormSetMatrixDimension(self, "_intercell", YES, spacing);
    [self setNeedsDisplay:YES];
}

- (CGFloat)interlineSpacing
{
    return PearsNSFormMatrixSize(self, "_intercell").height;
}

- (NSCell *)cellOfColumn:(NSInteger)column
{
    return column == 0 ? [self cellAtIndex:0] : nil;
}

- (NSCell *)cellAtIndex:(NSInteger)index
{
    return [self entryAtIndex:index];
}

- (NSCell *)entryAtIndex:(NSInteger)index
{
    if (index < 0 || index >= self.numberOfRows) return nil;
    return [self cellAtRow:index column:0];
}

- (void)setTitle:(NSString *)title ofEntry:(NSInteger)index
{
    NSCell *cell = [self entryAtIndex:index];
    if (cell == nil) return;
    [cell setTitle:title ?: @""];
}

@end
