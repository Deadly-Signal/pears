// SPDX-License-Identifier: MIT
#import <AppKit/NSSearchFieldCell.h>
#import <AppKit/NSButtonCell.h>
#import <AppKit/NSControl.h>
#import <AppKit/NSColor.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>
#import <objc/runtime.h>

@implementation NSSearchFieldCell

- (instancetype)init
{
    self = [super init];
    if (self != nil) {
        _sfFlags.maximumRecents = 10;
        _sfFlags.sendsImmediately = 1;
        _recentSearches = [[NSMutableArray alloc] init];
    }
    return self;
}
- (instancetype)initTextCell:(NSString *)string
{
    self = [super initTextCell:string];
    if (self != nil) {
        _sfFlags.maximumRecents = 10;
        _sfFlags.sendsImmediately = 1;
        _recentSearches = [[NSMutableArray alloc] init];
    }
    return self;
}
- (NSButtonCell *)searchButtonCell { return _searchButtonCell; }
- (void)setSearchButtonCell:(NSButtonCell *)cell
{
    _searchButtonCell = cell;
    [self.controlView setNeedsDisplay:YES];
}
- (NSButtonCell *)cancelButtonCell { return _cancelButtonCell; }
- (void)setCancelButtonCell:(NSButtonCell *)cell
{
    _cancelButtonCell = cell;
    [self.controlView setNeedsDisplay:YES];
}
- (NSMenu *)searchMenuTemplate { return _searchMenuTemplate; }
- (void)setSearchMenuTemplate:(NSMenu *)menu { _searchMenuTemplate = menu; }
- (BOOL)sendsWholeSearchString { return _sfFlags.sendsWholeSearchString; }
- (void)setSendsWholeSearchString:(BOOL)value { _sfFlags.sendsWholeSearchString = value; }
- (NSInteger)maximumRecents { return _sfFlags.maximumRecents; }
- (void)setMaximumRecents:(NSInteger)value
{
    _sfFlags.maximumRecents = (unsigned int)(value < 0 ? 0 : value > 255 ? 255 : value);
    if (_recentSearches.count > _sfFlags.maximumRecents)
        [_recentSearches removeObjectsInRange:NSMakeRange(_sfFlags.maximumRecents,
            _recentSearches.count - _sfFlags.maximumRecents)];
}
- (NSArray *)recentSearches { return [_recentSearches copy] ?: @[]; }
- (void)setRecentSearches:(NSArray *)values
{
    _recentSearches = values == nil ? [[NSMutableArray alloc] init] :
        [values mutableCopy];
    [self setMaximumRecents:self.maximumRecents];
}
- (NSString *)recentsAutosaveName { return _recentsAutosaveName; }
- (void)setRecentsAutosaveName:(NSString *)value
{
    // TODO: Keep standalone-cell persistence aligned with NSSearchField; the
    // control currently owns autosave and restores its recents from defaults.
    _recentsAutosaveName = [value copy];
}
- (BOOL)sendsSearchStringImmediately { return _sfFlags.sendsImmediately; }
- (void)setSendsSearchStringImmediately:(BOOL)value { _sfFlags.sendsImmediately = value; }
- (BOOL)isCenteredLook { return _sfFlags.centeredLook; }
- (void)setCenteredLook:(BOOL)value { _sfFlags.centeredLook = value; }
- (BOOL)resumeEditingOnCancel { return _sfFlags.resumeEditingOnCancel; }
- (void)setResumeEditingOnCancel:(BOOL)value { _sfFlags.resumeEditingOnCancel = value; }

- (NSRect)searchButtonRectForBounds:(NSRect)bounds
{
    return [self searchButtonRectForBounds:bounds focused:NO];
}
- (NSRect)searchButtonRectForBounds:(NSRect)bounds focused:(BOOL)focused
{
    (void)focused;
    double side = bounds.size.height < 18.0 ? bounds.size.height : 18.0;
    return NSMakeRect(NSMinX(bounds) + 3.0, NSMinY(bounds) +
        (bounds.size.height - side) / 2.0, side, side);
}
- (NSRect)cancelButtonRectForBounds:(NSRect)bounds
{
    double side = bounds.size.height < 16.0 ? bounds.size.height : 16.0;
    return NSMakeRect(NSMaxX(bounds) - side - 4.0, NSMinY(bounds) +
        (bounds.size.height - side) / 2.0, side, side);
}
- (NSRect)searchTextRectForBounds:(NSRect)bounds
{
    return [self searchTextRectForBounds:bounds focused:NO];
}
- (NSRect)searchTextRectForBounds:(NSRect)bounds focused:(BOOL)focused
{
    NSRect search = [self searchButtonRectForBounds:bounds focused:focused];
    NSRect cancel = [self cancelButtonRectForBounds:bounds];
    double left = NSMaxX(search) + 4.0;
    double right = _sfFlags.cancelVisible ? NSMinX(cancel) - 3.0 : NSMaxX(bounds) - 4.0;
    return NSMakeRect(left, NSMinY(bounds) + 1.0,
        right > left ? right - left : 0.0, bounds.size.height - 2.0);
}
- (NSRect)drawingRectForBounds:(NSRect)bounds
{
    return [self searchTextRectForBounds:bounds];
}
- (NSRect)titleRectForBounds:(NSRect)bounds
{
    return [self searchTextRectForBounds:bounds];
}
- (void)drawInteriorWithFrame:(NSRect)frame inView:(id)view
{
    [super drawInteriorWithFrame:[self searchTextRectForBounds:frame] inView:view];
    if (_searchButtonCell != nil)
        [_searchButtonCell drawWithFrame:[self searchButtonRectForBounds:frame] inView:view];
    if (_sfFlags.cancelVisible && _cancelButtonCell != nil)
        [_cancelButtonCell drawWithFrame:[self cancelButtonRectForBounds:frame] inView:view];
}
- (void)resetSearchButtonCell
{
    _searchButtonCell = nil;
    [self.controlView setNeedsDisplay:YES];
}
- (void)resetCancelButtonCell
{
    _cancelButtonCell = nil;
    [self.controlView setNeedsDisplay:YES];
}
- (void)setObjectValue:(id)value
{
    [super setObjectValue:value];
    _sfFlags.cancelVisible = [value respondsToSelector:@selector(length)] &&
        [(NSString *)value length] != 0;
    [self.controlView setNeedsDisplay:YES];
}
- (void)textDidChange:(id)notification
{
    (void)notification;
    _sfFlags.cancelVisible = self.stringValue.length != 0;
}
- (void)_addStringToRecentSearches:(NSString *)value
{
    if (value.length == 0)
        return;
    [_recentSearches removeObject:value];
    [_recentSearches insertObject:[value copy] atIndex:0];
    [self setMaximumRecents:self.maximumRecents];
}
- (void)_searchFieldClearRecents:(id)sender
{
    (void)sender;
    [_recentSearches removeAllObjects];
}
- (void)_searchFieldDoRecent:(id)sender
{
    if ([sender respondsToSelector:@selector(title)])
        self.stringValue = [sender title];
}
- (void)_searchFieldSearch:(id)sender
{
    (void)sender;
    [self _addStringToRecentSearches:self.stringValue];
    id control = self.controlView;
    if ([control respondsToSelector:@selector(sendAction:to:)])
        [control sendAction:sel_registerName("searchButtonClicked:") to:control];
}
- (void)_searchFieldCancel:(id)sender { (void)sender; self.stringValue = @""; }
- (BOOL)_isEmpty { return self.stringValue.length == 0; }
@end
