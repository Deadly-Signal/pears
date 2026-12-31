// SPDX-License-Identifier: MIT
#import <AppKit/NSTableViewDiffableDataSource.h>
#import <AppKit/NSTableColumn.h>
#import <AppKit/NSView.h>

int main(void)
{
    NSTableViewDiffableDataSourceSnapshot *snapshot =
        [[NSTableViewDiffableDataSourceSnapshot alloc] init];
    [snapshot appendSectionsWithIdentifiers:@[@"first", @"second"]];
    [snapshot appendItemsWithIdentifiers:@[@"a", @"b"]
                intoSectionWithIdentifier:@"first"];
    [snapshot appendItemsWithIdentifiers:@[@"c"]
                intoSectionWithIdentifier:@"second"];
    if (snapshot.numberOfSections != 2 || snapshot.numberOfItems != 3 ||
        [snapshot numberOfItemsInSection:@"first"] != 2 ||
        [snapshot indexOfItemIdentifier:@"c"] != 2)
        return 1;
    [snapshot moveItemWithIdentifier:@"c" beforeItemWithIdentifier:@"a"];
    if (![[snapshot itemIdentifiers] isEqual:@[@"c", @"a", @"b"]])
        return 2;

    NSTableView *table = [[NSTableView alloc]
        initWithFrame:NSMakeRect(0.0, 0.0, 120.0, 60.0)];
    NSTableColumn *column = [[NSTableColumn alloc] initWithIdentifier:@"value"];
    [table addTableColumn:column];
    NSTableViewDiffableDataSource *source = [[NSTableViewDiffableDataSource alloc]
        initWithTableView:table
        cellProvider:^NSView *(NSTableView *view, NSTableColumn *tableColumn,
                               NSInteger row, id identifier) {
            (void)view;
            (void)tableColumn;
            (void)row;
            (void)identifier;
            return [[NSView alloc] initWithFrame:NSZeroRect];
        }];
    [source applySnapshot:snapshot animatingDifferences:NO];
    if (table.numberOfRows != 3 || [source itemIdentifierForRow:0] == nil ||
        [source rowForItemIdentifier:@"b"] != 2 ||
        ![[source sectionIdentifierForRow:0] isEqual:@"second"])
        return 3;
    return 0;
}
