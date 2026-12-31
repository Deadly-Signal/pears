// SPDX-License-Identifier: MIT
// Cross-link table/outline selection, cell configuration, and accessibility.
#import <AppKit/NSOutlineView.h>
#import <AppKit/NSTableColumn.h>
#import <AppKit/NSTableCellView.h>
#import <AppKit/NSTextField.h>
#import <AppKit/NSEvent.h>

@interface NSObject (PearsFixtureRowState)
- (void)setSelected:(BOOL)selected;
- (BOOL)isSelected;
- (NSInteger)numberOfColumns;
@end

@interface NSEvent (PearsTableEditingFixture)
- (instancetype)initPearsWithType:(NSEventType)type keyCode:(unsigned short)keyCode
                          location:(NSPoint)location button:(NSInteger)button
                            deltaX:(double)deltaX deltaY:(double)deltaY
                           precise:(BOOL)precise modifierFlags:(NSEventModifierFlags)flags;
@end

@interface PearsTableOutlineFixture : NSObject <NSTableViewDataSource>
@property (nonatomic, strong) NSMutableArray *values;
@end

@implementation PearsTableOutlineFixture
- (instancetype)init
{
    self = [super init];
    if (self != nil)
        _values = [NSMutableArray arrayWithObjects:@"Alpha", @"Beta", nil];
    return self;
}
- (NSInteger)numberOfRowsInTableView:(id)tableView
{
    (void)tableView;
    return (NSInteger)self.values.count;
}
- (id)tableView:(id)tableView objectValueForTableColumn:(NSTableColumn *)column
            row:(NSInteger)row
{
    (void)tableView;
    (void)column;
    return row >= 0 && (NSUInteger)row < self.values.count ?
        self.values[(NSUInteger)row] : nil;
}
- (NSInteger)outlineView:(NSOutlineView *)view numberOfChildrenOfItem:(id)item
{
    (void)view;
    return item == nil ? 1 : ([item isEqual:@"Root"] ? 1 : 0);
}
- (id)outlineView:(NSOutlineView *)view child:(NSInteger)index ofItem:(id)item
{
    (void)view;
    if (index != 0)
        return nil;
    return item == nil ? @"Root" : ([item isEqual:@"Root"] ? @"Leaf" : nil);
}
- (BOOL)outlineView:(NSOutlineView *)view isItemExpandable:(id)item
{
    (void)view;
    return [item isEqual:@"Root"];
}
- (id)outlineView:(NSOutlineView *)view parentForItem:(id)item
{
    (void)view;
    return [item isEqual:@"Leaf"] ? @"Root" : nil;
}
@end

static void SendKey(NSTableView *table, unsigned short keyCode)
{
    NSEvent *event = [[NSEvent alloc] initPearsWithType:NSEventTypeKeyDown
        keyCode:keyCode location:NSZeroPoint button:0 deltaX:0 deltaY:0
        precise:NO modifierFlags:0];
    [table keyDown:event];
}

int main(void)
{
    PearsTableOutlineFixture *source = [[PearsTableOutlineFixture alloc] init];
    NSTableColumn *column = [[NSTableColumn alloc] initWithIdentifier:@"name"];
    column.title = @"Name";
    column.editable = YES;
    NSTableView *table = [[NSTableView alloc]
        initWithFrame:NSMakeRect(0, 0, 240, 100)];
    [table addTableColumn:column];
    table.dataSource = source;
    [table selectRow:0 byExtendingSelection:NO];
    SendKey(table, 125);
    if (table.numberOfRows != 2 || table.selectedRow != 1 ||
        ![table.accessibilityValue containsIndex:1])
        return 1;

    NSTableCellView *cell = [[NSTableCellView alloc]
        initWithFrame:[table rectOfRow:0]];
    NSTextField *field = [[NSTextField alloc] initWithFrame:NSZeroRect];
    cell.textField = field;
    cell.objectValue = @"Alpha";
    if (![field.stringValue isEqualToString:@"Alpha"] ||
        [table viewAtColumn:0 row:0 makeIfNecessary:NO] != nil)
        return 2;
    id rowView = [[NSClassFromString(@"NSTableRowView") alloc]
        initWithFrame:[table rectOfRow:0]];
    [rowView setSelected:YES];
    if (![rowView isSelected] || [rowView numberOfColumns] != 0)
        return 3;

    NSOutlineView *outline = [[NSOutlineView alloc]
        initWithFrame:NSMakeRect(0, 0, 240, 100)];
    [outline addTableColumn:[[NSTableColumn alloc] initWithIdentifier:@"tree"]];
    outline.dataSource = source;
    [outline reloadData];
    if (outline.numberOfRows != 1 || ![outline.accessibilityRole isEqual:@"AXOutline"])
        return 4;
    [outline expandItem:@"Root"];
    if (outline.numberOfRows != 2 || [outline rowForItem:@"Leaf"] != 1 ||
        [outline levelForRow:1] != 1)
        return 5;
    [outline collapseItem:@"Root"];
    return outline.numberOfRows != 1 ? 6 : 0;
}
