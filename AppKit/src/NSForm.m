// SPDX-License-Identifier: MIT
#import <AppKit/NSForm.h>
#import <AppKit/NSCell.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>

static char PearsNSFormEntriesKey;
static char PearsNSFormSelectedIndexKey;

static NSMutableArray *PearsNSFormEntries(NSForm *form, BOOL create)
{
    NSMutableArray *entries = objc_getAssociatedObject(form, &PearsNSFormEntriesKey);
    if (entries == nil && create) {
        entries = [NSMutableArray array];
        objc_setAssociatedObject(form, &PearsNSFormEntriesKey, entries,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return entries;
}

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

@implementation NSForm

- (id)addEntry:(NSString *)title
{
    return [self insertEntry:title atIndex:(NSInteger)PearsNSFormEntries(self, YES).count];
}

- (NSInteger)indexOfSelectedItem
{
    return PearsNSFormSelectedIndex(self);
}

- (id)insertEntry:(NSString *)title atIndex:(NSInteger)index
{
    NSMutableArray *entries = PearsNSFormEntries(self, YES);
    if (index < 0 || (NSUInteger)index > entries.count) return nil;

    NSCell *cell = [[NSCell alloc] initTextCell:title ?: @""];
    [entries insertObject:cell atIndex:(NSUInteger)index];
    NSInteger selected = PearsNSFormSelectedIndex(self);
    if (selected >= index) PearsNSFormSetSelectedIndex(self, selected + 1);
    return cell;
}

- (void)removeEntryAtIndex:(NSInteger)index
{
    NSMutableArray *entries = PearsNSFormEntries(self, NO);
    if (index < 0 || (NSUInteger)index >= entries.count) return;
    [entries removeObjectAtIndex:(NSUInteger)index];

    NSInteger selected = PearsNSFormSelectedIndex(self);
    if (selected == index)
        PearsNSFormSetSelectedIndex(self, entries.count == 0 ? -1 :
                                    (NSInteger)MIN((NSUInteger)index, entries.count - 1));
    else if (selected > index)
        PearsNSFormSetSelectedIndex(self, selected - 1);
}

- (NSCell *)cellOfColumn:(NSInteger)column
{
    return column == 0 ? [self entryAtIndex:0] : nil;
}

- (NSCell *)entryAtIndex:(NSInteger)index
{
    NSArray *entries = PearsNSFormEntries(self, NO);
    if (index < 0 || (NSUInteger)index >= entries.count) return nil;
    return entries[(NSUInteger)index];
}

- (void)setTitle:(NSString *)title ofEntry:(NSInteger)index
{
    NSCell *cell = [self entryAtIndex:index];
    if (cell == nil) return;
    [cell setTitle:title ?: @""];
}

@end
