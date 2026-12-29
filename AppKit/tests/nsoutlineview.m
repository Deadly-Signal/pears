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
@end

int main(void)
{
    NSOutlineView *outline = [[NSOutlineView alloc]
        initWithFrame:NSMakeRect(0.0, 0.0, 360.0, 220.0)];
    PearsOutlineFixtureSource *source = [[PearsOutlineFixtureSource alloc] init];
    NSTableColumn *column = [[NSTableColumn alloc] initWithIdentifier:@"name"];
    outline.dataSource = source;
    [outline addTableColumn:column];
    [outline reloadData];
    if (outline.numberOfRows != 4 || outline.tableColumns.count != 1)
        return 1;
    outline.outlineTableColumn = column;
    outline.indentationPerLevel = 22.0;
    outline.indentationMarkerFollowsCell = YES;
    outline.autoresizesOutlineColumn = YES;
    outline.autosaveExpandedItems = YES;
    outline.stronglyReferencesItems = YES;
    [outline expandItem:@"group"];
    if (outline.outlineTableColumn != column || outline.indentationPerLevel != 22.0 ||
        !outline.indentationMarkerFollowsCell || !outline.autoresizesOutlineColumn ||
        !outline.autosaveExpandedItems || !outline.stronglyReferencesItems ||
        ![outline isItemExpanded:@"group"] || [outline rowForItem:@"group"] != -1)
        return 2;
    [outline collapseItem:@"group"];
    return [outline isItemExpanded:@"group"] ? 3 : 0;
}
