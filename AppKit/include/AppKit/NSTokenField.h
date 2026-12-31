// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSTextField.h>
#import <Foundation/NSCharacterSet.h>

@class NSMenu;

@protocol NSTokenFieldDelegate <NSTextFieldDelegate>
@optional
- (id)tokenFieldCell:(id)cell completionsForSubstring:(NSString *)substring
        indexOfToken:(NSInteger)token indexOfSelectedItem:(NSInteger *)index;
- (id)tokenFieldCell:(id)cell representedObjectForEditingString:(NSString *)string;
- (id)tokenFieldCell:(id)cell editingStringForRepresentedObject:(id)object;
- (id)tokenFieldCell:(id)cell displayStringForRepresentedObject:(id)object;
- (BOOL)tokenFieldCell:(id)cell characterAtIndex:(NSUInteger)index
    shouldTerminateString:(NSString *)string;
- (NSArray *)tokenFieldCell:(id)cell shouldAddObjects:(NSArray *)objects
                     atIndex:(NSUInteger)index;
- (NSUInteger)tokenFieldCell:(id)cell styleForRepresentedObject:(id)object;
- (NSMenu *)tokenFieldCell:(id)cell menuForRepresentedObject:(id)object;
- (BOOL)tokenFieldCell:(id)cell hasMenuForRepresentedObject:(id)object;
@end

@interface NSTokenField : NSTextField {
@private
    long long _trackingRectTag;
}
@property (nonatomic, weak) id<NSTokenFieldDelegate> delegate;
@property (nonatomic) NSUInteger tokenStyle;
@property (nonatomic) double completionDelay;
@property (nonatomic, copy) NSCharacterSet *tokenizingCharacterSet;
+ (double)defaultCompletionDelay;
+ (NSCharacterSet *)defaultTokenizingCharacterSet;
- (id)tokenFieldCell;
- (BOOL)displaysTokenWhileEditing;
- (void)setDisplaysTokenWhileEditing:(BOOL)displays;
@end
