// SPDX-License-Identifier: MIT
#import <AppKit/NSForm.h>
#import <AppKit/NSCell.h>
#import <AppKit/NSFormCell.h>
#import <AppKit/NSFont.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSTextField.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSNotification.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>
#import <objc/message.h>
#import <objc/runtime.h>
#import <math.h>

@interface NSMatrix (PearsNSFormRowOperations)
- (void)addRowWithCells:(NSArray *)cells;
- (void)insertRow:(NSInteger)row withCells:(NSArray *)cells;
- (void)removeRow:(NSInteger)row;
@end

@interface NSObject (PearsNSFormTagLookup)
- (NSInteger)tag;
@end

static char PearsNSFormStateKey;
static char PearsNSFormEditorKey;
static char PearsNSFormEditingCellKey;

static NSString * const PearsNSFormSelectedIndexKey = @"selectedIndex";
static NSString * const PearsNSFormPreferredWidthKey = @"preferredTextFieldWidth";
static NSString * const PearsNSFormTextAlignmentKey = @"textAlignment";
static NSString * const PearsNSFormTitleAlignmentKey = @"titleAlignment";
static NSString * const PearsNSFormTextWritingDirectionKey = @"textWritingDirection";
static NSString * const PearsNSFormTitleWritingDirectionKey = @"titleWritingDirection";
static NSString * const PearsNSFormBezeledKey = @"bezeled";
static NSString * const PearsNSFormBorderedKey = @"bordered";
static NSString * const PearsNSFormTextFontKey = @"textFont";
static NSString * const PearsNSFormTitleFontKey = @"titleFont";
static NSString * const PearsNSFormTitleWidthsKey = @"titleWidths";

static NSMutableDictionary *PearsNSFormState(NSForm *form, BOOL create)
{
    NSMutableDictionary *state = objc_getAssociatedObject(form, &PearsNSFormStateKey);
    if (state == nil && create) {
        state = [NSMutableDictionary dictionary];
        objc_setAssociatedObject(form, &PearsNSFormStateKey, state,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return state;
}

static void PearsNSFormInvalidate(NSForm *form)
{
    [form setNeedsDisplay:YES];
    [form setNeedsLayout:YES];
    [form invalidateIntrinsicContentSize];
}

static NSInteger PearsNSFormSelectedIndex(NSForm *form)
{
    NSNumber *index = PearsNSFormState(form, NO)[PearsNSFormSelectedIndexKey];
    return index == nil ? -1 : index.integerValue;
}

static void PearsNSFormSetSelectedIndex(NSForm *form, NSInteger index)
{
    PearsNSFormState(form, YES)[PearsNSFormSelectedIndexKey] = @(index);
}

static void PearsNSFormForEachCell(NSForm *form, void (^body)(NSCell *cell))
{
    NSInteger rows = form.numberOfRows;
    for (NSInteger row = 0; row < rows; row++) {
        NSCell *cell = [form cellAtRow:row column:0];
        if (cell != nil) body(cell);
    }
}

static void PearsNSFormApplyAlignment(NSForm *form)
{
    NSMutableDictionary *state = PearsNSFormState(form, NO);
    NSNumber *textAlignment = state[PearsNSFormTextAlignmentKey];
    NSInteger alignment = textAlignment != nil ? textAlignment.integerValue : 0;
    PearsNSFormForEachCell(form, ^(NSCell *cell) {
        if ([cell respondsToSelector:@selector(setAlignment:)])
            [cell setAlignment:alignment];
    });
}

static void PearsNSFormApplyWritingDirections(NSForm *form)
{
    NSMutableDictionary *state = PearsNSFormState(form, NO);
    NSNumber *textDirection = state[PearsNSFormTextWritingDirectionKey];
    NSNumber *titleDirection = state[PearsNSFormTitleWritingDirectionKey];
    NSInteger direction = textDirection != nil ? textDirection.integerValue :
        (titleDirection != nil ? titleDirection.integerValue : -1);
    long long layoutDirection = direction == 1 ? 1 : 0;
    PearsNSFormForEachCell(form, ^(NSCell *cell) {
        if ([cell respondsToSelector:@selector(setUserInterfaceLayoutDirection:)])
            [cell setUserInterfaceLayoutDirection:layoutDirection];
    });
}

static void PearsNSFormApplyChrome(NSForm *form)
{
    NSMutableDictionary *state = PearsNSFormState(form, NO);
    NSNumber *bezeled = state[PearsNSFormBezeledKey];
    NSNumber *bordered = state[PearsNSFormBorderedKey];
    NSNumber *titleAlignment = state[PearsNSFormTitleAlignmentKey];
    PearsNSFormForEachCell(form, ^(NSCell *cell) {
        if (bezeled != nil && [cell respondsToSelector:@selector(setBezeled:)])
            [cell setBezeled:bezeled.boolValue];
        if (bordered != nil && [cell respondsToSelector:@selector(setBordered:)])
            [cell setBordered:bordered.boolValue];
        if (titleAlignment != nil &&
            [cell respondsToSelector:@selector(setTitleAlignment:)])
            ((void (*)(id, SEL, NSInteger))objc_msgSend)(
                cell, @selector(setTitleAlignment:), titleAlignment.integerValue);
    });
}

static CGFloat PearsNSFormMeasuredTitleWidth(NSForm *form)
{
    NSFont *font = PearsNSFormState(form, NO)[PearsNSFormTitleFontKey];
    if (font == nil) font = form.font;
    __block CGFloat maximum = 0.0;
    NSMutableArray *widths = [NSMutableArray array];
    PearsNSFormForEachCell(form, ^(NSCell *cell) {
        NSString *title = cell.title ?: @"";
        CGFloat width = (CGFloat)title.length * (font.pointSize > 0.0 ?
                          font.pointSize * 0.55 : 7.0);
        [widths addObject:@(width)];
        if (width > maximum) maximum = width;
    });
    PearsNSFormState(form, YES)[PearsNSFormTitleWidthsKey] = widths;
    return ceil(maximum);
}

static void PearsNSFormApplyCellWidths(NSForm *form, CGFloat titleWidth)
{
    PearsNSFormForEachCell(form, ^(NSCell *cell) {
        if ([cell isKindOfClass:[NSFormCell class]]) {
            [(NSFormCell *)cell setTitleWidth:titleWidth];
            [(NSFormCell *)cell setPreferredTextFieldWidth:
                form.preferredTextFieldWidth];
        }
    });
}

@implementation NSForm

- (id)addEntry:(NSString *)title
{
    return [self insertEntry:title atIndex:self.numberOfRows];
}

- (NSInteger)indexOfSelectedItem
{
    NSInteger row = self.selectedRow;
    if (row >= 0 && row < self.numberOfRows) return row;
    return PearsNSFormSelectedIndex(self);
}

- (void)selectCellAtRow:(NSInteger)row column:(NSInteger)column
{
    [super selectCellAtRow:row column:column];
    if (row >= 0 && row < self.numberOfRows && column == 0)
        PearsNSFormSetSelectedIndex(self, row);
    else if (self.selectedRow < 0)
        PearsNSFormSetSelectedIndex(self, -1);
}

- (void)deselectAllCells
{
    [super deselectAllCells];
    PearsNSFormSetSelectedIndex(self, -1);
}

- (id)insertEntry:(NSString *)title atIndex:(NSInteger)index
{
    NSInteger rowCount = self.numberOfRows;
    if (index < 0 || index > rowCount) return nil;

    NSFormCell *cell = [[NSFormCell alloc] initTextCell:title ?: @""];
    if (cell == nil) return nil;
    cell.font = self.font;
    NSMutableDictionary *state = PearsNSFormState(self, NO);
    NSFont *titleFont = state[PearsNSFormTitleFontKey];
    if (titleFont != nil) cell.titleFont = titleFont;
    NSNumber *alignment = state[PearsNSFormTextAlignmentKey];
    if (alignment != nil) [cell setAlignment:alignment.integerValue];
    NSNumber *direction = state[PearsNSFormTextWritingDirectionKey] ?:
        state[PearsNSFormTitleWritingDirectionKey];
    if (direction != nil && [cell respondsToSelector:@selector(setUserInterfaceLayoutDirection:)])
        [cell setUserInterfaceLayoutDirection:direction.integerValue == 1 ? 1 : 0];
    if (state[PearsNSFormBezeledKey] != nil)
        [cell setBezeled:[state[PearsNSFormBezeledKey] boolValue]];
    if (state[PearsNSFormBorderedKey] != nil)
        [cell setBordered:[state[PearsNSFormBorderedKey] boolValue]];
    [cell setEditable:YES];
    [cell setSelectable:YES];
    [cell setControlView:self];

    if (index == rowCount) {
        [self addRowWithCells:@[cell]];
    } else {
        [self insertRow:index withCells:@[cell]];
    }
    NSInteger selected = PearsNSFormSelectedIndex(self);
    if (selected >= index) PearsNSFormSetSelectedIndex(self, selected + 1);
    [self calcSize];
    PearsNSFormInvalidate(self);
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
                                    (index < rowCount - 1 ? index : rowCount - 2));
    else if (selected > index)
        PearsNSFormSetSelectedIndex(self, selected - 1);
    [self calcSize];
    PearsNSFormInvalidate(self);
}

- (void)setEntryWidth:(CGFloat)width
{
    if (!isfinite(width) || width < 0.0) return;
    NSSize size = self.cellSize;
    size.width = width;
    [self setCellSize:size];
    [self calcSize];
    PearsNSFormInvalidate(self);
}

- (CGFloat)entryWidth
{
    return self.cellSize.width;
}

- (void)setInterlineSpacing:(CGFloat)spacing
{
    if (!isfinite(spacing) || spacing < 0.0) return;
    NSSize intercell = self.intercellSpacing;
    intercell.height = spacing;
    [self setIntercellSpacing:intercell];
    [self calcSize];
    PearsNSFormInvalidate(self);
}

- (CGFloat)interlineSpacing
{
    return self.intercellSpacing.height;
}

- (CGFloat)preferredTextFieldWidth
{
    NSNumber *width = PearsNSFormState(self, NO)[PearsNSFormPreferredWidthKey];
    return width == nil ? 0.0 : width.doubleValue;
}

- (void)setPreferredTextFieldWidth:(CGFloat)width
{
    if (!isfinite(width) || width < 0.0) return;
    PearsNSFormState(self, YES)[PearsNSFormPreferredWidthKey] = @(width);
    NSSize size = self.cellSize;
    if (size.width <= 0.0 && width > 0.0) {
        size.width = width;
        [self setCellSize:size];
    }
    [self calcSize];
    PearsNSFormInvalidate(self);
}

- (void)calcSize
{
    NSInteger rows = self.numberOfRows;
    NSFont *font = self.font;
    CGFloat titleWidth = PearsNSFormMeasuredTitleWidth(self);
    PearsNSFormApplyCellWidths(self, titleWidth);
    CGFloat lineHeight = font != nil ? ceil(font.pointSize + 7.0) : 20.0;
    if (lineHeight < 1.0) lineHeight = 1.0;
    NSSize size = self.cellSize;
    CGFloat preferred = self.preferredTextFieldWidth;
    CGFloat frameWidth = self.frame.size.width;
    if (preferred > 0.0) size.width = MAX(size.width, preferred + titleWidth);
    else if (size.width <= 0.0) {
        if (frameWidth > 0.0) size.width = frameWidth;
        else size.width = 120.0;
    }
    if (rows > 0) size.height = lineHeight;
    (void)titleWidth;
    [self setCellSize:size];
    [self setNeedsLayout:YES];
    [self setNeedsDisplay:YES];
}

- (void)setFrameSize:(NSSize)size
{
    [super setFrameSize:size];
    [self calcSize];
    PearsNSFormInvalidate(self);
}

- (void)sizeToFit
{
    [self calcSize];
    NSInteger rows = self.numberOfRows;
    if (rows <= 0) {
        [self setFrameSize:NSZeroSize];
        return;
    }
    NSSize cellSize = self.cellSize;
    NSSize spacing = self.intercellSpacing;
    CGFloat width = cellSize.width;
    if (self.preferredTextFieldWidth > width)
        width = self.preferredTextFieldWidth;
    if (width <= 0.0) width = 120.0;
    CGFloat height = rows * cellSize.height + (rows - 1) * spacing.height;
    [self setFrameSize:NSMakeSize(width, height)];
}

- (NSCell *)cellOfColumn:(NSInteger)column
{
    if (column != 0 || self.numberOfRows <= 0) return nil;
    return [self cellAtRow:0 column:0];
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
    [self calcSize];
    PearsNSFormInvalidate(self);
}

- (NSInteger)indexOfCellWithTag:(NSInteger)tag
{
    NSInteger rows = self.numberOfRows;
    for (NSInteger row = 0; row < rows; row++) {
        NSCell *cell = [self cellAtRow:row column:0];
        if (cell != nil && [cell respondsToSelector:@selector(tag)] && [cell tag] == tag)
            return row;
    }
    return -1;
}

- (void)selectTextAtIndex:(NSInteger)index
{
    if (index < 0 || index >= self.numberOfRows) return;
    NSTextField *previousEditor = objc_getAssociatedObject(self, &PearsNSFormEditorKey);
    if (previousEditor != nil && previousEditor != self.window.firstResponder)
        [previousEditor resignFirstResponder];
    previousEditor = objc_getAssociatedObject(self, &PearsNSFormEditorKey);
    if (previousEditor != nil) [previousEditor removeFromSuperview];

    NSCell *cell = [self entryAtIndex:index];
    if (cell == nil || !cell.isEditable || !cell.isEnabled) return;
    [self selectCellAtRow:index column:0];
    PearsNSFormSetSelectedIndex(self, index);
    NSRect editorFrame = [self cellFrameAtRow:index column:0];
    NSTextField *editor = [[NSTextField alloc] initWithFrame:editorFrame];
    if (editor == nil) return;
    editor.stringValue = cell.stringValue ?: @"";
    NSCell *editorCell = (NSCell *)[editor cell];
    if (editorCell != nil)
        editorCell.font = cell.font ?: self.font;
    editor.editable = YES;
    editor.selectable = YES;
    editor.bezeled = cell.isBezeled;
    editor.bordered = cell.isBordered;
    editor.textAlignment = cell.alignment;
    editor.delegate = (id<NSTextFieldDelegate>)self;
    SEL formatterSelector = sel_registerName("formatter");
    SEL setFormatterSelector = sel_registerName("setFormatter:");
    if ([cell respondsToSelector:formatterSelector] &&
        [editor respondsToSelector:setFormatterSelector]) {
        id formatter = ((id (*)(id, SEL))objc_msgSend)(cell, formatterSelector);
        ((void (*)(id, SEL, id))objc_msgSend)(editor, setFormatterSelector, formatter);
    }
    objc_setAssociatedObject(self, &PearsNSFormEditorKey, editor,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &PearsNSFormEditingCellKey, cell,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self addSubview:editor];
    if (self.window != nil) (void)[self.window makeFirstResponder:editor];
    PearsNSFormInvalidate(self);
}

- (BOOL)control:(id)control textShouldBeginEditing:(id)editor
{
    return control == objc_getAssociatedObject(self, &PearsNSFormEditorKey) &&
        editor == control;
}

- (BOOL)control:(id)control textShouldEndEditing:(id)editor
{
    if (control != objc_getAssociatedObject(self, &PearsNSFormEditorKey) ||
        editor != control) return NO;
    NSCell *cell = objc_getAssociatedObject(self, &PearsNSFormEditingCellKey);
    if (cell == nil) return NO;
    NSCell *candidate = [cell copy];
    if (candidate == nil) return NO;
    [candidate setStringValue:[control stringValue] ?: @""];
    return ![candidate respondsToSelector:@selector(hasValidObjectValue)] ||
        [candidate hasValidObjectValue];
}

- (void)controlTextDidEndEditing:(NSNotification *)notification
{
    NSTextField *editor = objc_getAssociatedObject(self, &PearsNSFormEditorKey);
    if (editor == nil || notification.object != editor) return;
    NSCell *cell = objc_getAssociatedObject(self, &PearsNSFormEditingCellKey);
    if (cell != nil) {
        [cell setStringValue:editor.stringValue ?: @""];
        if ([cell respondsToSelector:@selector(objectValue)] &&
            [cell respondsToSelector:@selector(setObjectValue:)])
            [cell setObjectValue:editor.objectValue];
    }
    objc_setAssociatedObject(self, &PearsNSFormEditorKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &PearsNSFormEditingCellKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [editor removeFromSuperview];
    PearsNSFormInvalidate(self);
}

- (NSFont *)font
{
    NSFont *font = PearsNSFormState(self, NO)[PearsNSFormTextFontKey];
    if (font != nil) return font;
    NSCell *first = [self entryAtIndex:0];
    if (first.font != nil) return first.font;
    return [NSFont systemFontOfSize:13.0];
}

- (void)setFont:(NSFont *)font
{
    if (font != nil && ![font isKindOfClass:[NSFont class]]) return;
    NSMutableDictionary *state = PearsNSFormState(self, YES);
    if (font != nil) state[PearsNSFormTextFontKey] = font;
    else [state removeObjectForKey:PearsNSFormTextFontKey];
    PearsNSFormForEachCell(self, ^(NSCell *cell) { cell.font = font; });
    [self calcSize];
    PearsNSFormInvalidate(self);
}

- (void)setTextFont:(NSFont *)font
{
    [self setFont:font];
}

- (void)setTitleFont:(NSFont *)font
{
    if (font != nil && ![font isKindOfClass:[NSFont class]]) return;
    NSMutableDictionary *state = PearsNSFormState(self, YES);
    if (font != nil) state[PearsNSFormTitleFontKey] = font;
    else [state removeObjectForKey:PearsNSFormTitleFontKey];
    PearsNSFormForEachCell(self, ^(NSCell *cell) {
        if ([cell isKindOfClass:[NSFormCell class]])
            [(NSFormCell *)cell setTitleFont:font];
        else
            cell.font = font;
    });
    [self calcSize];
    PearsNSFormInvalidate(self);
}

- (void)setTextAlignment:(NSInteger)alignment
{
    PearsNSFormState(self, YES)[PearsNSFormTextAlignmentKey] = @(alignment);
    PearsNSFormApplyAlignment(self);
    PearsNSFormInvalidate(self);
}

- (void)setTitleAlignment:(NSInteger)alignment
{
    PearsNSFormState(self, YES)[PearsNSFormTitleAlignmentKey] = @(alignment);
    PearsNSFormApplyChrome(self);
    PearsNSFormInvalidate(self);
}

- (NSInteger)textAlignment
{
    NSNumber *alignment = PearsNSFormState(self, NO)[PearsNSFormTextAlignmentKey];
    return alignment == nil ? 0 : alignment.integerValue;
}

- (NSInteger)titleAlignment
{
    NSNumber *alignment = PearsNSFormState(self, NO)[PearsNSFormTitleAlignmentKey];
    return alignment == nil ? 0 : alignment.integerValue;
}

- (void)setTextBaseWritingDirection:(NSInteger)direction
{
    PearsNSFormState(self, YES)[PearsNSFormTextWritingDirectionKey] = @(direction);
    PearsNSFormApplyWritingDirections(self);
    PearsNSFormInvalidate(self);
}

- (void)setTitleBaseWritingDirection:(NSInteger)direction
{
    PearsNSFormState(self, YES)[PearsNSFormTitleWritingDirectionKey] = @(direction);
    PearsNSFormApplyWritingDirections(self);
    PearsNSFormInvalidate(self);
}

- (void)setBezeled:(BOOL)bezeled
{
    PearsNSFormState(self, YES)[PearsNSFormBezeledKey] = @(bezeled ? YES : NO);
    PearsNSFormApplyChrome(self);
    PearsNSFormInvalidate(self);
}

- (void)setBordered:(BOOL)bordered
{
    PearsNSFormState(self, YES)[PearsNSFormBorderedKey] = @(bordered ? YES : NO);
    PearsNSFormApplyChrome(self);
    PearsNSFormInvalidate(self);
}

@end
