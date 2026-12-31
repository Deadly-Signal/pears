// SPDX-License-Identifier: MIT
// Regression coverage for lazy browser matrix and path/selection consistency.
#import <AppKit/NSBrowser.h>
#import <AppKit/NSBrowserCell.h>
#import <AppKit/NSMatrix.h>

@interface BrowserPathTestDelegate : NSObject <NSBrowserDelegate>
@end

@implementation BrowserPathTestDelegate
- (long long)browser:(NSBrowser *)browser numberOfRowsInColumn:(long long)column
{
    (void)browser;
    return column < 2 ? 2 : 0;
}
- (id)browser:(NSBrowser *)browser child:(long long)index ofItem:(id)item
{
    (void)browser;
    (void)item;
    return [NSString stringWithFormat:@"c%lld", index];
}
- (BOOL)browser:(NSBrowser *)browser isLeafItem:(id)item
{
    (void)browser;
    return [item isEqualToString:@"c1"];
}
@end

int main(void)
{
    NSBrowser *browser = [[NSBrowser alloc]
        initWithFrame:NSMakeRect(0.0, 0.0, 320.0, 160.0)];
    BrowserPathTestDelegate *delegate = [[BrowserPathTestDelegate alloc] init];
    browser.delegate = delegate;
    browser.pathSeparator = @":";
    [browser addColumnForItem:nil];
    id matrix = [browser matrixInColumn:0];
    if (![matrix isKindOfClass:[NSMatrix class]] ||
        [(NSMatrix *)matrix numberOfRows] != 2 ||
        ![[[(NSMatrix *)matrix cellAtRow:1 column:0] objectValue]
            isEqualToString:@"c1"])
        return 1;
    if (![(NSBrowserCell *)[(NSMatrix *)matrix cellAtRow:0 column:0] isLeaf])
        return 6;
    [browser selectRow:0 inColumn:0];
    if (browser.lastColumn != 1 ||
        ![browser.path isEqualToString:@"c0"] ||
        [browser numberOfRowsInColumn:1] != 2 ||
        ![(NSBrowserCell *)[(NSMatrix *)matrix cellAtRow:0 column:0] isLoaded])
        return 2;
    [browser selectRow:1 inColumn:0];
    if ([(NSBrowserCell *)[(NSMatrix *)matrix cellAtRow:0 column:0] isLoaded] ||
        ![(NSBrowserCell *)[(NSMatrix *)matrix cellAtRow:1 column:0] isLoaded])
        return 7;
    if (![browser setPath:@"c1:c0"] ||
        ![browser.path isEqualToString:@"c1:c0"] ||
        [browser selectedRowInColumn:1] != 0)
        return 3;
    browser.pathSeparator = @"/";
    if (![browser.path isEqualToString:@"c1/c0"])
        return 4;
    [browser reloadColumn:0];
    if (![browser.path isEqualToString:@"c1/c0"])
        return 5;
    return 0;
}
