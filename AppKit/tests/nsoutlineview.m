// SPDX-License-Identifier: MIT
// Checks table state and outline options without claiming row rendering.
#import <AppKit/NSOutlineView.h>
#import <AppKit/NSTableColumn.h>

@interface PearsOutlineFixtureSource : NSObject <NSTableViewDataSource>
@end
@implementation PearsOutlineFixtureSource
- (NSInteger)numberOfRowsInTableView:(id)tableView
{
    (void)tableView;
    return 4;
}
- (NSInteger)outlineView:(NSOutlineView *)view numberOfChildrenOfItem:(id)item
{
    (void)view;
    return item == nil ? 2 : ([item isEqual:@"root"] ? 1 : 0);
}
- (id)outlineView:(NSOutlineView *)view child:(NSInteger)index ofItem:(id)item
{
    (void)view;
    if (item == nil && index == 0) return @"root";
    if ([item isEqual:@"root"] && index == 0) return @"leaf";
    return nil;
}
- (BOOL)outlineView:(NSOutlineView *)view isItemExpandable:(id)item
{
    (void)view;
    return [item isEqual:@"root"];
}
- (id)outlineView:(NSOutlineView *)view parentForItem:(id)item
{
    (void)view;
    return [item isEqual:@"leaf"] ? @"root" : nil;
}
@end

@interface PearsOutlineFixtureDelegate : NSObject <NSTableViewDelegate>
@property NSInteger willExpandCount;
@property NSInteger didExpandCount;
@property NSInteger willCollapseCount;
@property NSInteger didCollapseCount;
@property BOOL vetoExpansion;
@end
@implementation PearsOutlineFixtureDelegate
- (BOOL)outlineView:(NSOutlineView *)view shouldExpandItem:(id)item
{
    (void)view;
    (void)item;
    return !self.vetoExpansion;
}
- (void)outlineViewItemWillExpand:(id)item
{
    (void)item;
    ++self.willExpandCount;
}
- (void)outlineViewItemDidExpand:(id)item
{
    (void)item;
    ++self.didExpandCount;
}
- (void)outlineViewItemWillCollapse:(id)item
{
    (void)item;
    ++self.willCollapseCount;
}
- (void)outlineViewItemDidCollapse:(id)item
{
    (void)item;
    ++self.didCollapseCount;
}
@end

int main(void)
{
    NSOutlineView *outline = [[NSOutlineView alloc]
        initWithFrame:NSMakeRect(0.0, 0.0, 360.0, 220.0)];
    PearsOutlineFixtureSource *source = [[PearsOutlineFixtureSource alloc] init];
    PearsOutlineFixtureDelegate *delegate = [[PearsOutlineFixtureDelegate alloc] init];
    NSTableColumn *column = [[NSTableColumn alloc] initWithIdentifier:@"name"];
    outline.dataSource = source;
    outline.delegate = delegate;
    [outline addTableColumn:column];
    [outline reloadData];
    if (outline.numberOfRows != 1 || outline.tableColumns.count != 1)
        return 1;
    outline.outlineTableColumn = column;
    outline.indentationPerLevel = 22.0;
    outline.indentationMarkerFollowsCell = YES;
    outline.autoresizesOutlineColumn = YES;
    outline.autosaveExpandedItems = YES;
    outline.stronglyReferencesItems = YES;
    [outline expandItem:@"root" expandChildren:YES];
    if (outline.outlineTableColumn != column || outline.indentationPerLevel != 22.0 ||
        !outline.indentationMarkerFollowsCell || !outline.autoresizesOutlineColumn ||
        !outline.autosaveExpandedItems || !outline.stronglyReferencesItems ||
        ![outline isItemExpanded:@"root"] || ![outline isItemExpanded:@"leaf"] ||
        [outline rowForItem:@"root"] != 0 || [outline rowForItem:@"leaf"] != 1 ||
        ![[outline itemAtRow:1] isEqual:@"leaf"] ||
        ![[outline parentForItem:@"leaf"] isEqual:@"root"] ||
        [outline parentForItem:@"root"] != nil ||
        [outline parentForItem:nil] != nil ||
        [outline levelForRow:1] != 1 ||
        [outline childIndexForItem:@"leaf"] != 0 ||
        [outline childIndexForItem:@"root"] != -1 ||
        [outline childIndexForItem:nil] != -1 ||
        [outline numberOfChildrenOfItem:nil] != 2 ||
        ![[outline child:0 ofItem:nil] isEqual:@"root"] ||
        [outline numberOfChildrenOfItem:@"root"] != 1 ||
        ![outline isExpandable:@"root"] || [outline isExpandable:@"leaf"] ||
        [outline child:2 ofItem:nil] != nil)
        return 2;
    if (outline.numberOfRows != 2 ||
        delegate.willExpandCount != 1 || delegate.didExpandCount != 1)
        return 5;
    [outline expandItem:@"leaf"];
    if (delegate.willExpandCount != 1 || delegate.didExpandCount != 1)
        return 6;
    delegate.vetoExpansion = YES;
    [outline collapseItem:@"root"];
    if (delegate.willCollapseCount != 1 || delegate.didCollapseCount != 1)
        return 7;
    delegate.vetoExpansion = NO;
    [outline expandItem:@"root"];
    [outline collapseItem:@"root"];
    if (delegate.willCollapseCount != 1 || delegate.didCollapseCount != 1)
        return 8;
    [outline expandItem:@"root" expandChildren:YES];
    [outline reloadData];
    if (outline.numberOfRows != 2 || ![outline isItemExpanded:@"root"] ||
        ![outline isItemExpanded:@"leaf"] ||
        [outline rowForItem:@"leaf"] != 1)
        return 3;
    [outline collapseItem:@"root" collapseChildren:YES];
    return outline.numberOfRows != 1 || [outline isItemExpanded:@"root"] ||
        [outline isItemExpanded:@"leaf"] ? 4 : 0;
}
