// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSTextFieldCell.h>

@class NSButtonCell, NSMenu, NSArray, NSMutableArray;

@interface NSSearchFieldCell : NSTextFieldCell {
@private
    struct {
        unsigned int sendsWholeSearchString:1; unsigned int maximumRecents:8;
        unsigned int cancelVisible:1; unsigned int reserved2:2;
        unsigned int disableText:1; unsigned int menuTracking:1;
        unsigned int deferredUpdate:1; unsigned int sendsImmediately:1;
        unsigned int centeredLook:1; unsigned int reserved3:3;
        unsigned int subclassOverridesRectForSearchButtonWhenCentered:2;
        unsigned int subclassOverridesRectForSearchTextWhenCentered:2;
        unsigned int subclassOverridesRectForCancelButtonWhenCentered:2;
        unsigned int resumeEditingOnCancel:1;
        unsigned int registeredForEffectiveSemanticContextChanges:1;
        unsigned int reserved:4;
    } _sfFlags;
    NSButtonCell *_searchButtonCell;
    NSButtonCell *_cancelButtonCell;
    NSMenu *_searchMenuTemplate;
    NSString *_recentsAutosaveName;
    NSMutableArray *_recentSearches;
    NSMenu *_searchMenu;
    NSTimer *_partialStringTimer;
    NSImage *_activeSearchImage;
    NSImage *_inactiveSearchImage;
    NSImage *_activeCancelImage;
    NSImage *_inactiveCancelImage;
}
@property (nonatomic, retain) NSButtonCell *searchButtonCell;
@property (nonatomic, retain) NSButtonCell *cancelButtonCell;
@property (nonatomic, retain) NSMenu *searchMenuTemplate;
@property (nonatomic) BOOL sendsWholeSearchString;
@property (nonatomic) NSInteger maximumRecents;
@property (nonatomic, copy) NSArray *recentSearches;
@property (nonatomic, copy) NSString *recentsAutosaveName;
@property (nonatomic) BOOL sendsSearchStringImmediately;
- (NSRect)searchButtonRectForBounds:(NSRect)bounds;
- (NSRect)searchButtonRectForBounds:(NSRect)bounds focused:(BOOL)focused;
- (NSRect)cancelButtonRectForBounds:(NSRect)bounds;
- (NSRect)searchTextRectForBounds:(NSRect)bounds;
- (NSRect)searchTextRectForBounds:(NSRect)bounds focused:(BOOL)focused;
- (void)resetSearchButtonCell;
- (void)resetCancelButtonCell;
- (void)textDidChange:(id)notification;
- (void)_addStringToRecentSearches:(NSString *)string;
@end
