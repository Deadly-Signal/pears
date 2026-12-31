// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSTextField.h>

@class NSArray;
@class NSMenu;

@protocol NSSearchFieldDelegate <NSTextFieldDelegate>
@optional
- (signed char)searchField:(id)searchField shouldChangeCancelButtonVisibility:(signed char)visibility;
- (void)searchField:(id)searchField didChangeScopeState:(NSInteger)selectedScope;
@end

// Tahoe's search-field storage begins immediately after NSTextField's 0x320-byte
// instance. Keep these four words in place even though behavior is stored out of line.
@interface NSSearchField : NSTextField {
@private
    struct { unsigned int _reserved2:2; unsigned int _isSearching:1; unsigned int _reserved:29; } _sfFlags;
    unsigned int _reserved2;
    unsigned int _reserved3;
    unsigned int _reserved4;
}
@property (nonatomic, copy) NSArray *recentSearches;
@property (nonatomic, copy) NSString *recentsAutosaveName;
@property (nonatomic, retain) NSMenu *searchMenuTemplate;
@property (nonatomic) signed char sendsWholeSearchString;
@property (nonatomic) signed char sendsSearchStringImmediately;
@property (nonatomic) NSInteger maximumRecents;
@property (nonatomic, weak) id<NSSearchFieldDelegate> delegate;
@property (nonatomic, copy) NSArray *scopeButtonTitles;
@property (nonatomic) NSInteger selectedScopeButtonIndex;
@property (nonatomic, readonly) NSRect searchTextBounds;
@property (nonatomic, readonly) NSRect searchButtonBounds;
@property (nonatomic, readonly) NSRect cancelButtonBounds;
- (void)performSearch:(id)sender;
- (void)cancelOperation:(id)sender;
- (void)_updateSearchingState;
- (void)updateCell:(id)cell;
- (signed char)sendAction:(SEL)action to:(id)target;
- (void)searchButtonClicked:(id)sender;
@end
