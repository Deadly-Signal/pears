// SPDX-License-Identifier: MIT
// Batch coverage for browser navigation, dispatch, and branch-cell rendering state.
#import <AppKit/NSBrowser.h>
#import <AppKit/NSBrowserCell.h>

@interface BrowserBatchTarget : NSObject
@property (nonatomic) NSInteger clicks;
@property (nonatomic) NSInteger doubles;
- (void)clicked:(id)sender;
- (void)doubleClicked:(id)sender;
@end

@implementation BrowserBatchTarget
- (void)clicked:(id)sender { (void)sender; self.clicks++; }
- (void)doubleClicked:(id)sender { (void)sender; self.doubles++; }
@end

@interface BrowserBatchDelegate : NSObject <NSBrowserDelegate>
@end

@implementation BrowserBatchDelegate
- (long long)browser:(NSBrowser *)browser numberOfRowsInColumn:(long long)column
{
    (void)browser;
    return column < 2 ? 2 : 0;
}
- (id)browser:(NSBrowser *)browser child:(long long)index ofItem:(id)item
{
    (void)browser;
    return [NSString stringWithFormat:@"%@%lld", item ?: @"r", index];
}
- (BOOL)browser:(NSBrowser *)browser isLeafItem:(id)item
{
    (void)browser;
    return [item isEqual:@"r1"];
}
@end

int main(void)
{
    NSBrowser *browser = [[NSBrowser alloc]
        initWithFrame:NSMakeRect(0.0, 0.0, 300.0, 120.0)];
    BrowserBatchDelegate *delegate = [[BrowserBatchDelegate alloc] init];
    browser.delegate = delegate;
    browser.action = @selector(clicked:);
    browser.doubleAction = @selector(doubleClicked:);
    BrowserBatchTarget *target = [[BrowserBatchTarget alloc] init];
    browser.target = target;
    [browser addColumnForItem:nil];
    [browser selectRow:0 inColumn:0];
    if (browser.lastColumn != 1 || [browser numberOfRowsInColumn:1] != 2)
        return 1;
    [browser doClick:browser];
    [browser doDoubleClick:browser];
    if (target.clicks != 1 || target.doubles != 1)
        return 2;

    NSBrowserCell *cell = [[NSBrowserCell alloc] initTextCell:@"branch"];
    cell.leaf = NO;
    cell.loaded = NO;
    if (cell.isLeaf || cell.isLoaded)
        return 3;
    cell.loaded = YES;
    cell.leaf = YES;
    if (!cell.isLeaf || !cell.isLoaded)
        return 4;
    return 0;
}
