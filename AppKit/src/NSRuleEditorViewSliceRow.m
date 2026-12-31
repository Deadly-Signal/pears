// SPDX-License-Identifier: MIT
#import <AppKit/NSRuleEditor.h>

@implementation NSRuleEditorViewSlice
@end

@implementation NSRuleEditorViewSliceRow
- (void)_setRowType:(NSUInteger)type { _rowType = (NSInteger)type; }
- (NSUInteger)_rowType { return (NSUInteger)_rowType; }
- (BOOL)isEditable { return _sliceRowFlags.editable != 0; }
- (void)setEditable:(signed char)value { _sliceRowFlags.editable = value != 0; }
@end
