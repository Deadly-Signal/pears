// SPDX-License-Identifier: MIT
#import <AppKit/NSLocalStatusItem.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>
static char PearsLocalStatusEditModeKey;
@implementation NSLocalStatusItem
- (id)_initWithStatusBar:(id)bar length:(double)length priority:(long long)priority systemInsertOrder:(long long)order activeItem:(id)item {
    (void)priority; (void)order; (void)item;
    (void)bar; (void)length;
    if ((self = [super init])) { }
    return self;
}
- (signed char)unclippedInMenuBar { return _unclippedInMenuBar; }
- (void)setUnclippedInMenuBar:(signed char)value { _unclippedInMenuBar = value != 0; }
- (signed char)editMode { return [objc_getAssociatedObject(self, &PearsLocalStatusEditModeKey) boolValue]; }
- (void)setEditMode:(signed char)value { objc_setAssociatedObject(self, &PearsLocalStatusEditModeKey, @(value != 0), OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (void)_setVisible:(signed char)visible temporary:(signed char)temporary {
    (void)temporary;
    self.visible = visible;
}
- (void)_uninstall { self.visible = NO; }
@end
